import 'server-only';

import { cache } from 'react';

import { getSupabaseServerClient } from '@kit/supabase/server-client';

import { ALL_MODULES } from '~/lib/services/user-permissions.service';

/**
 * Raw facts about the signed-in user, fetched in ONE request via the
 * `get_home_context()` RPC (migration 00091). Cached per request, so the
 * /home layout and the page under it share the same call.
 *
 * Before, the layout alone made 6-7 requests (getUserType, profile
 * permissions, default org, org modules, agent role) and the ticket list
 * made 3 more for the org allowlist. Each request costs ~1 s on the current
 * Supabase compute, so this was most of the wait on every screen.
 */
export interface HomeContext {
  agent: {
    id: string;
    role: string | null;
    profile_id: string | null;
    tenant_id: string | null;
  } | null;
  org_user: {
    id: string;
    profile_id: string | null;
    organization_id: string | null;
  } | null;
  agent_profile_modules: string[] | null;
  org_user_profile_modules: string[] | null;
  agent_default_org_found: boolean | null;
  agent_default_org_modules: string[] | null;
  org_user_org_found: boolean | null;
  org_user_org_modules: string[] | null;
  active_org_user_org_ids: string[];
  agent_org_ids: string[];
}

export const getHomeContext = cache(async (): Promise<HomeContext | null> => {
  const client = getSupabaseServerClient();
  // Not in the generated Database types yet (added in 00091).
  const rpc = client.rpc.bind(client) as unknown as (
    fn: string,
  ) => Promise<{ data: unknown; error: { message: string } | null }>;
  const { data, error } = await rpc('get_home_context');

  if (error) {
    console.error('[home-context] get_home_context failed', error.message);
    return null;
  }

  return (data as HomeContext | null) ?? null;
});

/** Same role mapping the layout used: admin/supervisor → admin, agent → agent, else client. */
export function roleFromContext(
  ctx: HomeContext | null,
): 'admin' | 'agent' | 'client' {
  const role = ctx?.agent?.role;
  if (role === 'admin' || role === 'supervisor') return 'admin';
  if (role === 'agent') return 'agent';
  return 'client';
}

function nonEmpty(list: string[] | null | undefined): string[] | null {
  return list && list.length > 0 ? list : null;
}

/**
 * Same rules as getUserAllowedModules() in user-permissions.service, applied
 * to data that was already fetched. `null` means "all allowed".
 */
export function allowedModulesFromContext(
  ctx: HomeContext | null,
): string[] | null {
  if (!ctx) return null;

  const { agent, org_user: orgUser } = ctx;

  // getUserType: readonly agents with an org membership are org users.
  let type: 'tdx_agent' | 'org_user' | 'unknown' = 'unknown';
  if (agent && agent.role === 'readonly' && orgUser) type = 'org_user';
  else if (agent) type = 'tdx_agent';
  else if (orgUser) type = 'org_user';

  if (type === 'tdx_agent' && agent) {
    if (agent.role === 'admin') return [...ALL_MODULES];

    const profileModules = agent.profile_id
      ? nonEmpty(ctx.agent_profile_modules)
      : null;

    if (ctx.agent_default_org_found) {
      const orgModules = ctx.agent_default_org_modules ?? null;
      if (orgModules && profileModules) {
        return profileModules.filter((m) => orgModules.includes(m));
      }
      if (orgModules) return orgModules;
    }

    return profileModules;
  }

  if (type === 'org_user' && orgUser) {
    const orgModules = ctx.org_user_org_found
      ? (ctx.org_user_org_modules ?? null)
      : null;
    if (!orgModules) return null;

    if (orgUser.profile_id) {
      const profileModules = nonEmpty(ctx.org_user_profile_modules);
      if (profileModules) {
        const profileSet = new Set(profileModules);
        return orgModules.filter((m) => profileSet.has(m));
      }
    }

    return orgModules;
  }

  return null;
}
