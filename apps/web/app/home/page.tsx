import { redirect } from 'next/navigation';

import { getSupabaseServerClient } from '@kit/supabase/server-client';

import { requireUserInServerComponent } from '~/lib/server/require-user-in-server-component';
import { allowedModulesFromContext, getHomeContext } from '~/lib/server/home-context';
import {
  calculateAIPerformance,
  getLatestInsights,
} from '~/lib/services/ai-insights.service';

import { DashboardClient } from './_components/dashboard-client';

/* -------------------------------------------------------------------------- */
/*  Types                                                                      */
/* -------------------------------------------------------------------------- */

export interface KpiData {
  openTickets: number;
  openTicketsChange: number;
  overdue: number;
  overdueChange: number;
  resolvedToday: number;
  resolvedTodayChange: number;
  avgResolutionTimeHours: number;
  avgResolutionTimeChange: number;
}

export interface WeeklyDataPoint {
  day: string;
  tickets: number;
  resolved: number;
}

export interface PriorityTicket {
  id: string;
  ticketId: string;
  title: string;
  priority: 'critical' | 'high' | 'medium' | 'low';
  requester: string;
  time: string;
  status: string;
  orgName: string | null;
}

export interface RecentActivityItem {
  user: string;
  action: string;
  ticket: string;
  time: string;
}

export interface SlaHealthData {
  onTrack: number;
  atRisk: number;
  breached: number;
  complianceThisMonth: number;
}

export interface AiPerformanceData {
  autoClassificationRate: number;
  aiResolvedNoHuman: number;
  aiAssistedResolution: number;
}

export interface AiInsightData {
  type: 'classification' | 'suggestion' | 'analysis' | 'completed';
  title: string;
  content: string;
  confidence?: number;
}

interface DashboardUser {
  id?: string;
  email?: string | null;
  user_metadata?: Record<string, unknown> | null;
}

export interface DashboardData {
  userName: string;
  kpis: KpiData;
  weeklyData: WeeklyDataPoint[];
  priorityTickets: PriorityTicket[];
  recentActivity: RecentActivityItem[];
  slaHealth: SlaHealthData;
  aiPerformance: AiPerformanceData;
  aiInsights: AiInsightData[];
}

/* -------------------------------------------------------------------------- */
/*  Helpers                                                                    */
/* -------------------------------------------------------------------------- */

function getRelativeTime(date: string): string {
  const now = new Date();
  const then = new Date(date);
  const diffMs = now.getTime() - then.getTime();
  const diffMin = Math.floor(diffMs / 60000);

  if (diffMin < 1) return 'just now';
  if (diffMin < 60) return `${diffMin} min ago`;

  const diffHours = Math.floor(diffMin / 60);
  if (diffHours < 24) return `${diffHours} hour${diffHours > 1 ? 's' : ''} ago`;

  const diffDays = Math.floor(diffHours / 24);
  return `${diffDays} day${diffDays > 1 ? 's' : ''} ago`;
}

function getDayLabel(dateStr: string): string {
  const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  return days[new Date(dateStr).getDay()] ?? '';
}

/* -------------------------------------------------------------------------- */
/*  Data Fetching                                                              */
/* -------------------------------------------------------------------------- */

async function fetchDashboardData(
  orgId: string | null | undefined,
  user: DashboardUser | null,
): Promise<DashboardData> {
  const client = getSupabaseServerClient();
  // The caller already resolved the authenticated user (cached per request via
  // requireUserInServerComponent), so we reuse its claims instead of issuing
  // more auth.getUser() round-trips here.
  const userId = user?.id ?? '';

  // Resolve organization filter for this user
  // If orgId passed (from ?org= param) → filter by that org
  // If no orgId → check if user is org_user → auto-filter by their org
  // If neither → no filter (TDX admin sees all)
  let effectiveOrgId: string | null = orgId ?? null;

  if (!effectiveOrgId && userId) {
    try {
      const { data: orgUser } = await client
        .from('organization_users')
        .select('organization_id')
        .eq('user_id', userId)
        .eq('is_active', true)
        .maybeSingle();
      effectiveOrgId = orgUser?.organization_id ?? null;
    } catch { /* ignore — no org filter */ }
  }

  // Helper: apply org filter to a ticket query builder
  function applyOrgFilter<T>(query: T): T {
    if (effectiveOrgId) {
      return (query as any).eq('organization_id', effectiveOrgId);
    }
    return query;
  }

  const now = new Date();
  const todayStart = new Date(now);
  todayStart.setHours(0, 0, 0, 0);

  const lastWeekStart = new Date(now);
  lastWeekStart.setDate(lastWeekStart.getDate() - 7);

  const prevWeekStart = new Date(now);
  prevWeekStart.setDate(prevWeekStart.getDate() - 14);

  // ---------- Parallel queries ----------
  const [
    openTicketsResult,
    overdueResult,
    resolvedTodayResult,
    resolvedLastWeekResult,
    prevWeekOpenResult,
    prevWeekOverdueResult,
    prevWeekResolvedResult,
    weeklyCreatedResult,
    weeklyResolvedResult,
    priorityTicketsResult,
    recentActivityResult,
    slaOnTrackResult,
    slaAtRiskResult,
    slaBreachedResult,
    agentResult,
  ] = await Promise.all([
    // KPI: Open tickets (statuses that are not resolved/closed/cancelled)
    applyOrgFilter(
      client
        .from('tickets')
        .select('id', { count: 'exact', head: true })
        .in('status', ['new', 'assigned', 'in_progress', 'pending', 'testing']),
    ),

    // KPI: Overdue tickets (sla_breach_at in the past, still open)
    applyOrgFilter(client
      .from('tickets')
      .select('id', { count: 'exact', head: true })
      .in('status', ['new', 'assigned', 'in_progress', 'pending', 'testing'])
      .lt('sla_breach_at', now.toISOString())),

    // KPI: Resolved today
    applyOrgFilter(client
      .from('tickets')
      .select('id', { count: 'exact', head: true })
      .in('status', ['resolved', 'closed'])
      .gte('resolved_at', todayStart.toISOString())),

    // For avg resolution time: resolved last 7 days
    applyOrgFilter(client
      .from('tickets')
      .select('created_at, resolved_at')
      .in('status', ['resolved', 'closed'])
      .gte('resolved_at', lastWeekStart.toISOString())
      .not('resolved_at', 'is', null)),

    // Previous week comparison: open tickets count at prev week
    applyOrgFilter(client
      .from('tickets')
      .select('id', { count: 'exact', head: true })
      .in('status', ['new', 'assigned', 'in_progress', 'pending', 'testing'])
      .lte('created_at', lastWeekStart.toISOString())),

    // Previous week comparison: overdue
    applyOrgFilter(client
      .from('tickets')
      .select('id', { count: 'exact', head: true })
      .in('status', ['new', 'assigned', 'in_progress', 'pending', 'testing'])
      .lt('sla_breach_at', lastWeekStart.toISOString())),

    // Previous week comparison: resolved in that day
    applyOrgFilter(client
      .from('tickets')
      .select('id', { count: 'exact', head: true })
      .in('status', ['resolved', 'closed'])
      .gte('resolved_at', new Date(lastWeekStart.getTime() - 86400000).toISOString())
      .lt('resolved_at', lastWeekStart.toISOString())),

    // Weekly chart: tickets created per day (last 7 days)
    applyOrgFilter(client
      .from('tickets')
      .select('created_at')
      .gte('created_at', lastWeekStart.toISOString())),

    // Weekly chart: tickets resolved per day (last 7 days)
    applyOrgFilter(client
      .from('tickets')
      .select('resolved_at')
      .in('status', ['resolved', 'closed'])
      .gte('resolved_at', lastWeekStart.toISOString())
      .not('resolved_at', 'is', null)),

    // Priority tickets: top critical/high open tickets + org name
    applyOrgFilter(client
      .from('tickets')
      .select('id, ticket_number, title, urgency, status, created_at, requester_email, organization_id, organization:organizations!tickets_organization_id_fkey(name)')
      .in('urgency', ['critical', 'high'])
      .in('status', ['new', 'assigned', 'in_progress', 'pending'])
      .order('priority', { ascending: false })
      .order('created_at', { ascending: false })
      .limit(5)),

    // Recent activity: latest ticket updates (followups + status changes)
    client
      .from('tickets')
      .select('id, ticket_number, title, status, updated_at, requester_email, assigned_agent_id')
      .is('deleted_at', null)
      .order('updated_at', { ascending: false })
      .limit(6),

    // SLA Health
    applyOrgFilter(client
      .from('tickets')
      .select('id', { count: 'exact', head: true })
      .in('status', ['new', 'assigned', 'in_progress', 'pending', 'testing'])
      .gt('sla_due_date', new Date(now.getTime() + 3600000).toISOString())),

    applyOrgFilter(client
      .from('tickets')
      .select('id', { count: 'exact', head: true })
      .in('status', ['new', 'assigned', 'in_progress', 'pending', 'testing'])
      .lte('sla_due_date', new Date(now.getTime() + 3600000).toISOString())
      .gt('sla_due_date', now.toISOString())),

    applyOrgFilter(client
      .from('tickets')
      .select('id', { count: 'exact', head: true })
      .in('status', ['new', 'assigned', 'in_progress', 'pending', 'testing'])
      .lte('sla_due_date', now.toISOString())),

    // Current user's agent row — needed for the tenant-scoped AI sections.
    // Folded into this parallel block so it no longer adds a sequential
    // round-trip after the KPIs resolve (and it's only fetched once now,
    // instead of the two duplicate agents lookups it replaced).
    userId
      ? client.from('agents').select('tenant_id').eq('user_id', userId).maybeSingle()
      : Promise.resolve({ data: null as { tenant_id: string } | null }),
  ]);

  // ---------- Compute KPIs ----------
  const openCount = openTicketsResult.count ?? 0;
  const overdueCount = overdueResult.count ?? 0;
  const resolvedTodayCount = resolvedTodayResult.count ?? 0;

  const prevOpenCount = prevWeekOpenResult.count ?? 0;
  const prevOverdueCount = prevWeekOverdueResult.count ?? 0;
  const prevResolvedCount = prevWeekResolvedResult.count ?? 0;

  function calcChange(current: number, previous: number): number {
    if (previous === 0) return current > 0 ? 100 : 0;
    return Math.round(((current - previous) / previous) * 100);
  }

  // Avg resolution time
  let avgHours = 0;
  const resolvedRows = resolvedLastWeekResult.data ?? [];

  if (resolvedRows.length > 0) {
    const totalMs = resolvedRows.reduce((sum, row) => {
      const created = new Date(row.created_at).getTime();
      const resolved = new Date(row.resolved_at).getTime();
      return sum + (resolved - created);
    }, 0);
    avgHours = Math.round((totalMs / resolvedRows.length / 3600000) * 10) / 10;
  }

  // ---------- Weekly chart data ----------
  const createdRows = weeklyCreatedResult.data ?? [];
  const resolvedChartRows = weeklyResolvedResult.data ?? [];

  const weeklyMap: Record<string, { tickets: number; resolved: number }> = {};
  const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  for (let i = 6; i >= 0; i--) {
    const d = new Date(now);
    d.setDate(d.getDate() - i);
    const label = getDayLabel(d.toISOString());
    weeklyMap[label] = { tickets: 0, resolved: 0 };
  }

  for (const row of createdRows) {
    const label = getDayLabel(row.created_at);
    if (weeklyMap[label]) weeklyMap[label]!.tickets++;
  }

  for (const row of resolvedChartRows) {
    const label = getDayLabel(row.resolved_at);
    if (weeklyMap[label]) weeklyMap[label]!.resolved++;
  }

  const weeklyData: WeeklyDataPoint[] = Object.entries(weeklyMap).map(
    ([day, data]) => ({ day, ...data }),
  );

  // ---------- Priority tickets ----------
  const priorityTickets: PriorityTicket[] = (
    priorityTicketsResult.data ?? []
  ).map((t) => {
    const statusMap: Record<string, string> = {
      new: 'Open',
      assigned: 'Open',
      in_progress: 'In Progress',
      pending: 'Pending',
      testing: 'Testing',
    };

    return {
      id: t.ticket_number ?? `TKT-${t.id.slice(0, 4)}`,
      ticketId: t.id,
      title: t.title,
      priority: (t.urgency ?? 'medium') as PriorityTicket['priority'],
      requester: t.requester_email ?? 'Unknown',
      time: getRelativeTime(t.created_at),
      status: statusMap[t.status] ?? t.status,
      orgName: (t.organization as any)?.name ?? null,
    };
  });

  // ---------- Recent activity ----------
  const recentActivity: RecentActivityItem[] = (
    recentActivityResult.data ?? []
  ).map((t: any) => ({
    user: t.requester_email ?? 'System',
    action: `ticket ${t.status}`,
    ticket: t.ticket_number ?? `TKT-${t.id?.slice(0, 4)}`,
    time: getRelativeTime(t.updated_at ?? t.created_at),
  }));

  // ---------- SLA health percentages ----------
  const totalSla =
    (slaOnTrackResult.count ?? 0) +
    (slaAtRiskResult.count ?? 0) +
    (slaBreachedResult.count ?? 0);

  const slaHealth: SlaHealthData =
    totalSla > 0
      ? {
          onTrack: Math.round(((slaOnTrackResult.count ?? 0) / totalSla) * 100),
          atRisk: Math.round(((slaAtRiskResult.count ?? 0) / totalSla) * 100),
          breached: Math.round(
            ((slaBreachedResult.count ?? 0) / totalSla) * 100,
          ),
          complianceThisMonth:
            100 -
            Math.round(((slaBreachedResult.count ?? 0) / totalSla) * 100),
        }
      : { onTrack: 85, atRisk: 12, breached: 3, complianceThisMonth: 94 };

  // ---------- AI performance + insights ----------
  // Both are tenant-scoped and depend only on the agent row resolved in the
  // parallel block above (no more duplicate agents lookups). Performance reads
  // ticket counts; insights read the cron-populated cache. They're independent,
  // so we run them together instead of one-after-another.
  let aiPerformance: AiPerformanceData = {
    autoClassificationRate: 0,
    aiResolvedNoHuman: 0,
    aiAssistedResolution: 0,
  };
  let aiInsights: AiInsightData[] = [];

  const tenantId = agentResult.data?.tenant_id ?? null;

  if (tenantId) {
    const [perfResult, insightsResult] = await Promise.all([
      calculateAIPerformance(client, tenantId).catch(() => null),
      // We ONLY read cached insights here. Generation calls an LLM
      // (gpt-4o-mini) and now lives exclusively in the /api/cron/ai-insights
      // job (see vercel.json) — it must never block a page render.
      getLatestInsights(client, tenantId).catch(() => []),
    ]);

    if (perfResult) {
      aiPerformance = {
        autoClassificationRate: perfResult.autoClassificationRate,
        aiResolvedNoHuman: perfResult.aiResolvedNoHuman,
        aiAssistedResolution: perfResult.aiAssistedResolution,
      };
    }

    aiInsights = insightsResult.map((i) => ({
      type: i.insight_type === 'pattern' ? 'analysis' as const
          : i.insight_type === 'recommendation' ? 'suggestion' as const
          : i.insight_type === 'alert' ? 'analysis' as const
          : 'analysis' as const,
      title: i.title,
      content: i.description,
      confidence: i.confidence ? Math.round(i.confidence * 100) : undefined,
    }));
  }

  // ---------- User name ----------
  const userName =
    (user?.user_metadata?.display_name as string | undefined) ??
    user?.email?.split('@')[0] ??
    'User';

  return {
    userName,
    kpis: {
      openTickets: openCount,
      openTicketsChange: calcChange(openCount, prevOpenCount),
      overdue: overdueCount,
      overdueChange: calcChange(overdueCount, prevOverdueCount),
      resolvedToday: resolvedTodayCount,
      resolvedTodayChange: calcChange(resolvedTodayCount, prevResolvedCount),
      avgResolutionTimeHours: avgHours,
      avgResolutionTimeChange: -15, // fallback; would compare with previous period
    },
    weeklyData,
    priorityTickets,
    recentActivity,
    slaHealth,
    aiPerformance,
    aiInsights,
  };
}

/* -------------------------------------------------------------------------- */
/*  Page (Server Component)                                                    */
/* -------------------------------------------------------------------------- */

interface HomePageProps {
  searchParams: Promise<{ org?: string }>;
}

export default async function HomePage({ searchParams }: HomePageProps) {
  // requireUserInServerComponent resolves the user once per request (cached)
  // and returns the JWT claims (id/email/user_metadata). We thread it through
  // the rest of the page so nothing re-fetches the user over the network.
  const user = await requireUserInServerComponent();

  // If the user's allowed modules don't include dashboard, bounce them to
  // their first allowed module so they land on something they can use.
  let redirectPath: string | null = null;
  try {
    if (user?.id) {
      // Same cached get_home_context() call the layout already made.
      const allowed = allowedModulesFromContext(await getHomeContext());
      if (allowed && !allowed.includes('dashboard')) {
        const moduleToPath: Record<string, string> = {
          inbox: '/home/inbox',
          tickets: '/home/tickets',
          problems: '/home/problems',
          changes: '/home/changes',
          projects: '/home/projects',
          assets: '/home/assets',
          kb: '/home/kb',
          service_catalog: '/home/service-catalog',
          automations: '/home/automations',
          reports: '/home/reports',
        };
        const preferredOrder = [
          'tickets',
          'inbox',
          'reports',
          'kb',
          'service_catalog',
          'problems',
          'changes',
          'projects',
          'assets',
          'automations',
        ];
        const target =
          preferredOrder.find((m) => allowed.includes(m)) ?? allowed[0];
        redirectPath = target ? moduleToPath[target] ?? null : null;
      }
    }
  } catch {
    // ignore; fall through to rendering the dashboard
  }
  if (redirectPath) redirect(redirectPath);

  const params = await searchParams;

  let data: DashboardData;

  try {
    data = await fetchDashboardData(params.org, user);
  } catch {
    // Fallback data when tables do not exist yet (pre-migration)
    data = {
      userName: 'John',
      kpis: {
        openTickets: 247,
        openTicketsChange: 12,
        overdue: 18,
        overdueChange: -5,
        resolvedToday: 34,
        resolvedTodayChange: 8,
        avgResolutionTimeHours: 4.2,
        avgResolutionTimeChange: -15,
      },
      weeklyData: [
        { day: 'Mon', tickets: 42, resolved: 38 },
        { day: 'Tue', tickets: 38, resolved: 35 },
        { day: 'Wed', tickets: 45, resolved: 40 },
        { day: 'Thu', tickets: 52, resolved: 45 },
        { day: 'Fri', tickets: 48, resolved: 50 },
        { day: 'Sat', tickets: 15, resolved: 12 },
        { day: 'Sun', tickets: 8, resolved: 10 },
      ],
      priorityTickets: [
        {
          id: 'TKT-1247',
          title: 'Production server down - Database connection failing',
          priority: 'critical',
          requester: 'Sarah Johnson',
          time: '5 min ago',
          status: 'Open',
        },
        {
          id: 'TKT-1246',
          title: 'Cannot access email on mobile device',
          priority: 'high',
          requester: 'Mike Chen',
          time: '12 min ago',
          status: 'In Progress',
        },
        {
          id: 'TKT-1245',
          title: 'Request for new software license - Adobe Creative Cloud',
          priority: 'high',
          requester: 'Emma Davis',
          time: '25 min ago',
          status: 'Pending',
        },
        {
          id: 'TKT-1244',
          title: 'VPN connection intermittent issues',
          priority: 'medium',
          requester: 'Alex Turner',
          time: '1 hour ago',
          status: 'In Progress',
        },
      ],
      recentActivity: [
        { user: 'John Doe', action: 'resolved', ticket: 'TKT-1243', time: '2 min ago' },
        { user: 'Lisa Wang', action: 'commented on', ticket: 'TKT-1240', time: '8 min ago' },
        { user: 'Tom Harris', action: 'assigned', ticket: 'TKT-1239', time: '15 min ago' },
        { user: 'Sarah Johnson', action: 'created', ticket: 'TKT-1247', time: '5 min ago' },
      ],
      slaHealth: { onTrack: 85, atRisk: 12, breached: 3, complianceThisMonth: 94 },
      aiPerformance: {
        autoClassificationRate: 94,
        aiResolvedNoHuman: 23,
        aiAssistedResolution: 68,
      },
      aiInsights: [
        {
          type: 'analysis',
          title: 'Pattern Detected',
          content:
            '15 similar database connection issues reported in the last 2 hours. Possible infrastructure problem.',
          confidence: 87,
        },
        {
          type: 'suggestion',
          title: 'Recommendation',
          content:
            'Consider creating a Problem ticket to investigate recurring database timeout issues.',
        },
      ],
    };
  }

  return <DashboardClient data={data} />;
}
