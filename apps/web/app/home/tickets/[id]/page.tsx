import { notFound } from 'next/navigation';

import { getSupabaseServerClient } from '@kit/supabase/server-client';

import { requireUserInServerComponent } from '~/lib/server/require-user-in-server-component';
import {
  addFollower,
  type TicketFollower,
} from '~/lib/services/ticket-followers.service';

import { TicketDetailClient } from './_components/ticket-detail-client';

type RpcUntyped = (
  fn: string,
  args?: Record<string, unknown>,
) => Promise<{ data: unknown; error: { message: string } | null }>;

interface TicketDetailPageProps {
  params: Promise<{ id: string }>;
}

export default async function TicketDetailPage({
  params,
}: TicketDetailPageProps) {
  const { id } = await params;
  console.log('[TicketDetail] Loading ticket:', id);

  const client = getSupabaseServerClient();

  // ---------- One round trip: auth (cached) + everything else ----------
  // get_ticket_detail (migration 00091) returns the ticket and every related
  // list this page needs in ONE request, under the caller's RLS. It replaced
  // ~18 separate PostgREST requests (ticket, followups, tasks, solutions,
  // attachments, agents, groups, categories, orgs, org users, agent links,
  // followers, requester, conversation, portal activity, readonly agents,
  // messages), each of which costs ~1 s on the current Supabase compute.
  // eslint-disable-next-line @typescript-eslint/no-explicit-any
  type Row = any;
  type TicketDetailBundle = {
    ticket: Row;
    agent_record: { id: string; role: string; tenant_id: string } | null;
    followups: Row[];
    tasks: Row[];
    solutions: Row[];
    attachments: Row[];
    staff_agents: Row[];
    readonly_agents: Row[];
    groups: Row[];
    categories: Row[];
    organizations: Row[];
    org_user_ids: string[];
    agent_org_ids: string[];
    followers: TicketFollower[];
    requester: Row | null;
    portal_conversation: Array<Record<string, unknown>>;
    portal_activity: Array<Record<string, unknown>>;
  };

  const [authClaims, bundleResult] = await Promise.all([
    requireUserInServerComponent(),
    // Not in the generated Database types yet (added in 00091).
    (client.rpc.bind(client) as unknown as RpcUntyped)('get_ticket_detail', {
      p_ticket_id: id,
    }),
  ]);

  const bundle = (bundleResult.data ?? null) as TicketDetailBundle | null;
  const ticket = bundle?.ticket ?? null;
  const authUser = authClaims?.sub ? { id: authClaims.sub } : null;

  console.log('[TicketDetail] Ticket query result:', {
    hasData: !!ticket,
    error: bundleResult.error?.message ?? null,
    ticketId: ticket?.id,
    status: ticket?.status,
  });

  if (bundleResult.error || !bundle || !ticket) {
    console.error('[TicketDetail] Ticket not found, calling notFound()');
    notFound();
  }

  // ---------- Resolve current user role from the fetched record ----------
  const agentRecord = bundle.agent_record;
  let userRole: 'admin' | 'agent' | 'client' = 'client';
  const currentAgentId: string | null = agentRecord?.id ?? null;
  if (agentRecord?.role === 'admin' || agentRecord?.role === 'supervisor') {
    userRole = 'admin';
  } else if (agentRecord?.role === 'agent') {
    userRole = 'agent';
  } else {
    userRole = 'client';
  }

  // ---------- Cross-org access guard ----------
  // Uses the organization_users / agent_organizations lists that came back
  // in the bundle (they also feed the scoped assignee list below).
  const orgUserIdList = bundle.org_user_ids ?? [];
  const agentOrgIdList = bundle.agent_org_ids ?? [];

  if (authUser && userRole === 'client') {
    const ticketOrgId = (ticket as { organization_id: string | null }).organization_id;

    if (!ticketOrgId) {
      // Orphaned ticket without an org — only staff can see it.
      notFound();
    }

    const userInOrgViaPortal = orgUserIdList.includes(authUser.id);
    const userInOrgViaAgentLink =
      Boolean(currentAgentId) && agentOrgIdList.includes(currentAgentId as string);

    if (!userInOrgViaPortal && !userInOrgViaAgentLink) {
      console.warn('[TicketDetail] cross-org access blocked', {
        userId: authUser.id,
        ticketId: id,
        ticketOrgId,
      });
      notFound();
    }
  }

  // Followers visible only to TDX staff; the fetch already happened.
  const followers = userRole === 'client' ? [] : (bundle.followers ?? []);

  // Auto-follow on view (fire-and-forget): any agent who opens a ticket
  // becomes a follower so future updates reach them. Idempotent.
  if (currentAgentId && userRole !== 'client' && agentRecord?.tenant_id) {
    addFollower(client, {
      tenantId: agentRecord.tenant_id,
      ticketId: id,
      agentId: currentAgentId,
      reason: 'view',
    }).catch(() => {});
  }

  // Merge: TDX staff + readonly agents of the ticket's org (portal users of
  // that org, plus agents explicitly linked via agent_organizations).
  const staffAgents = bundle.staff_agents ?? [];
  const scopedReadonlyAgents = bundle.readonly_agents ?? [];

  const mergedAgentsMap = new Map<string, Row>();
  [...staffAgents, ...scopedReadonlyAgents].forEach((a) => {
    if (a?.id) mergedAgentsMap.set(a.id, a);
  });
  const agentsResult = {
    data: [...mergedAgentsMap.values()].sort((a, b) =>
      (a.name ?? '').localeCompare(b.name ?? ''),
    ),
  };
  const groupsResult = { data: bundle.groups ?? [] };
  const categoriesResult = { data: bundle.categories ?? [] };
  const organizationsResult = { data: bundle.organizations ?? [] };
  const followupsResult = { data: bundle.followups ?? [] };
  const tasksResult = { data: bundle.tasks ?? [] };
  const solutionsResult = { data: bundle.solutions ?? [] };
  const attachmentsResult = { data: bundle.attachments ?? [] };

  console.log('[TicketDetail] Related data:', {
    followups: followupsResult.data.length,
    tasks: tasksResult.data.length,
    solutions: solutionsResult.data.length,
    attachments: attachmentsResult.data.length,
    agents: agentsResult.data.length,
    groups: groupsResult.data.length,
    categories: categoriesResult.data.length,
  });

  // ---------- Resolve relations safely ----------
  const assignedAgent = ticket.assigned_agent_id
    ? agentsResult.data.find((a: any) => a.id === ticket.assigned_agent_id) ?? null
    : null;

  const assignedGroup = ticket.assigned_group_id
    ? groupsResult.data.find((g: any) => g.id === ticket.assigned_group_id) ?? null
    : null;

  const category = ticket.category_id
    ? categoriesResult.data.find((c: any) => c.id === ticket.category_id) ?? null
    : null;

  const requester = bundle.requester ?? null;
  // Portal activity only applies when the ticket has an org and a requester
  // email; the RPC returns [] otherwise.
  const portalActivity = bundle.portal_activity ?? [];
  const portalConversation = bundle.portal_conversation ?? [];

  console.log('[TicketDetail] Resolved relations:', {
    assignedAgent: assignedAgent?.name ?? null,
    assignedGroup: assignedGroup?.name ?? null,
    category: category?.name ?? null,
    requester: requester?.name ?? null,
  });

  // ---------- Build safe enriched ticket ----------
  const enrichedTicket = {
    id: ticket.id ?? '',
    ticket_number: ticket.ticket_number ?? '',
    title: ticket.title ?? 'Untitled',
    description: ticket.description ?? '',
    status: ticket.status ?? 'new',
    type: ticket.type ?? 'incident',
    urgency: ticket.urgency ?? 'medium',
    impact: ticket.impact ?? 'medium',
    priority: ticket.priority ?? 3,
    channel: ticket.channel ?? null,
    tags: ticket.tags ?? [],
    tenant_id: ticket.tenant_id ?? '',
    created_at: ticket.created_at ?? new Date().toISOString(),
    updated_at: ticket.updated_at ?? null,
    first_response_at: ticket.first_response_at ?? null,
    resolved_at: ticket.resolved_at ?? null,
    closed_at: ticket.closed_at ?? null,
    sla_applies: ticket.sla_applies ?? false,
    sla_due_date: ticket.sla_due_date ?? null,
    sla_breached: ticket.sla_breached ?? false,
    sla_target_minutes: ticket.sla_target_minutes ?? null,
    mitigation_due_at: ticket.mitigation_due_at ?? null,
    mitigation_at: ticket.mitigation_at ?? null,
    mitigation_note: ticket.mitigation_note ?? null,
    correction_plan_at: ticket.correction_plan_at ?? null,
    correction_committed_date: ticket.correction_committed_date ?? null,
    correction_plan_note: ticket.correction_plan_note ?? null,
    requester_email: ticket.requester_email ?? null,
    assigned_agent_id: ticket.assigned_agent_id ?? null,
    assigned_group_id: ticket.assigned_group_id ?? null,
    category_id: ticket.category_id ?? null,
    organization_id: ticket.organization_id ?? null,
    assigned_agent: assignedAgent,
    assigned_group: assignedGroup,
    category: category,
    organization: ticket.organization_id
      ? (organizationsResult.data ?? []).find((o: any) => o.id === ticket.organization_id) ?? null
      : null,
    ai_classification: ticket.ai_classification ?? null,
    ai_summary: ticket.ai_summary ?? null,
    ai_suggested_solution: ticket.ai_suggested_solution ?? null,
  };

  console.log('[TicketDetail] Rendering with enrichedTicket:', {
    id: enrichedTicket.id,
    title: enrichedTicket.title,
    status: enrichedTicket.status,
    type: enrichedTicket.type,
  });

  return (
    <TicketDetailClient
      ticket={enrichedTicket}
      followups={userRole === 'client'
        ? (followupsResult.data ?? []).filter((f: any) => !f.is_private)
        : (followupsResult.data ?? [])}
      tasks={tasksResult.data ?? []}
      solutions={solutionsResult.data ?? []}
      attachments={attachmentsResult.data ?? []}
      requester={requester}
      agents={agentsResult.data ?? []}
      groups={groupsResult.data ?? []}
      categories={categoriesResult.data ?? []}
      organizations={organizationsResult.data ?? []}
      portalConversation={portalConversation}
      portalActivity={portalActivity}
      userRole={userRole}
      followers={followers}
      currentAgentId={currentAgentId}
    />
  );
}
