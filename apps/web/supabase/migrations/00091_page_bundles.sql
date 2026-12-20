-- 00091: one round trip per page instead of ~20.
--
-- On the current Supabase compute every PostgREST request costs ~0.5-2 s of
-- fixed overhead, while the queries themselves run in milliseconds. The
-- /home layout, the ticket list and the ticket detail each fired 6-20
-- separate requests, so a page took 20-40 s. These functions return the
-- same rows those requests returned, in one call.
--
-- All three are SECURITY INVOKER: they run as the calling user, so every
-- table read below goes through exactly the same RLS policies as the
-- individual PostgREST queries they replace. They only read.
--
-- Additive and safe to apply before the code that uses it is deployed.
-- Rollback: DROP FUNCTION public.get_home_context(),
--           public.get_ticket_detail(uuid), public.get_org_selector();

BEGIN;

-- ---------------------------------------------------------------------------
-- get_home_context: who the caller is, for the layout, list and detail pages.
-- Mirrors getUserType / getUserAllowedModules inputs and the ticket list's
-- org allowlist. Allowed modules are still computed in TypeScript from these
-- raw inputs so the rules stay in one place.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_home_context()
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public
AS $$
  WITH a AS (
    SELECT id, role, profile_id, tenant_id
    FROM agents
    WHERE user_id = (SELECT auth.uid())
    LIMIT 1
  ),
  ou AS (
    SELECT id, profile_id, organization_id
    FROM organization_users
    WHERE user_id = (SELECT auth.uid())
    LIMIT 1
  ),
  default_org AS (
    -- .eq('is_default', true).maybeSingle(): exactly one row, else none.
    SELECT CASE WHEN count(*) = 1 THEN min(organization_id::text)::uuid END AS organization_id
    FROM agent_organizations
    WHERE agent_id = (SELECT id FROM a) AND is_default = true
  )
  SELECT jsonb_build_object(
    'agent', (SELECT to_jsonb(a) FROM a),
    'org_user', (SELECT to_jsonb(ou) FROM ou),
    'agent_profile_modules', (
      SELECT jsonb_agg(pp.resource) FROM profile_permissions pp
      WHERE pp.profile_id = (SELECT profile_id FROM a)
    ),
    'org_user_profile_modules', (
      SELECT jsonb_agg(pp.resource) FROM profile_permissions pp
      WHERE pp.profile_id = (SELECT profile_id FROM ou)
    ),
    'agent_default_org_modules', (
      SELECT to_jsonb(o.enabled_modules) FROM organizations o
      WHERE o.id = (SELECT organization_id FROM default_org)
    ),
    'agent_default_org_found', (SELECT organization_id IS NOT NULL FROM default_org),
    'org_user_org_modules', (
      SELECT to_jsonb(o.enabled_modules) FROM organizations o
      WHERE o.id = (SELECT organization_id FROM ou)
    ),
    'org_user_org_found', EXISTS (
      SELECT 1 FROM organizations o WHERE o.id = (SELECT organization_id FROM ou)
    ),
    'active_org_user_org_ids', COALESCE((
      SELECT jsonb_agg(DISTINCT x.organization_id) FROM organization_users x
      WHERE x.user_id = (SELECT auth.uid()) AND x.is_active = true
        AND x.organization_id IS NOT NULL
    ), '[]'::jsonb),
    'agent_org_ids', COALESCE((
      SELECT jsonb_agg(DISTINCT x.organization_id) FROM agent_organizations x
      WHERE x.agent_id = (SELECT id FROM a) AND x.organization_id IS NOT NULL
    ), '[]'::jsonb)
  );
$$;

-- ---------------------------------------------------------------------------
-- get_ticket_detail: everything /home/tickets/[id] needs, in one call.
-- Returns NULL when the ticket doesn't exist or RLS hides it.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_ticket_detail(p_ticket_id uuid)
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public
AS $$
  WITH t AS (
    SELECT * FROM tickets WHERE id = p_ticket_id AND deleted_at IS NULL
  ),
  org_user_ids AS (
    SELECT ou.user_id FROM organization_users ou
    WHERE ou.organization_id = (SELECT organization_id FROM t)
      AND ou.is_active = true AND ou.user_id IS NOT NULL
  ),
  agent_org_ids AS (
    SELECT ao.agent_id FROM agent_organizations ao
    WHERE ao.organization_id = (SELECT organization_id FROM t)
  ),
  conv AS (
    SELECT id FROM inbox_conversations WHERE ticket_id = p_ticket_id LIMIT 1
  )
  SELECT CASE WHEN NOT EXISTS (SELECT 1 FROM t) THEN NULL ELSE jsonb_build_object(
    'ticket', (SELECT to_jsonb(t) FROM t),
    'agent_record', (
      SELECT to_jsonb(x) FROM (
        SELECT id, role, tenant_id FROM agents
        WHERE user_id = (SELECT auth.uid()) LIMIT 1
      ) x
    ),
    'followups', COALESCE((
      SELECT jsonb_agg(to_jsonb(f) ORDER BY f.created_at)
      FROM ticket_followups f WHERE f.ticket_id = p_ticket_id
    ), '[]'::jsonb),
    'tasks', COALESCE((
      SELECT jsonb_agg(to_jsonb(x) ORDER BY x.created_at)
      FROM ticket_tasks x WHERE x.ticket_id = p_ticket_id
    ), '[]'::jsonb),
    'solutions', COALESCE((
      SELECT jsonb_agg(to_jsonb(x) ORDER BY x.created_at)
      FROM ticket_solutions x WHERE x.ticket_id = p_ticket_id
    ), '[]'::jsonb),
    'attachments', COALESCE((
      SELECT jsonb_agg(to_jsonb(x) ORDER BY x.created_at)
      FROM ticket_attachments x WHERE x.ticket_id = p_ticket_id
    ), '[]'::jsonb),
    'staff_agents', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'id', g.id, 'user_id', g.user_id, 'name', g.name,
        'avatar_url', g.avatar_url, 'email', g.email, 'role', g.role
      ) ORDER BY g.name)
      FROM agents g
      WHERE g.role IN ('admin', 'supervisor', 'agent') AND g.is_active = true
    ), '[]'::jsonb),
    'readonly_agents', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'id', g.id, 'user_id', g.user_id, 'name', g.name,
        'avatar_url', g.avatar_url, 'email', g.email, 'role', g.role
      ))
      FROM agents g
      WHERE g.is_active = true AND g.role = 'readonly'
        AND (g.user_id IN (SELECT user_id FROM org_user_ids)
             OR g.id IN (SELECT agent_id FROM agent_org_ids))
    ), '[]'::jsonb),
    'groups', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('id', x.id, 'name', x.name) ORDER BY x.name)
      FROM groups x
    ), '[]'::jsonb),
    'categories', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('id', x.id, 'name', x.name) ORDER BY x.name)
      FROM categories x
    ), '[]'::jsonb),
    'organizations', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('id', x.id, 'name', x.name) ORDER BY x.name)
      FROM organizations x WHERE x.is_active = true
    ), '[]'::jsonb),
    'org_user_ids', COALESCE((SELECT jsonb_agg(user_id) FROM org_user_ids), '[]'::jsonb),
    'agent_org_ids', COALESCE((SELECT jsonb_agg(agent_id) FROM agent_org_ids), '[]'::jsonb),
    'followers', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'agent_id', tf.agent_id,
        'name', g.name, 'email', g.email, 'avatar_url', g.avatar_url, 'user_id', g.user_id,
        'added_at', tf.added_at, 'added_reason', tf.added_reason, 'is_auto', tf.is_auto
      ) ORDER BY tf.added_at)
      FROM ticket_followers tf
      LEFT JOIN agents g ON g.id = tf.agent_id
      WHERE tf.ticket_id = p_ticket_id
    ), '[]'::jsonb),
    -- contacts by email, .maybeSingle(): exactly one match, else none.
    'requester', (
      SELECT CASE WHEN count(*) = 1 THEN (array_agg(jsonb_build_object(
        'id', c.id, 'name', c.name, 'email', c.email, 'phone', c.phone, 'company', c.company
      )))[1] END
      FROM contacts c
      WHERE c.email = (SELECT requester_email FROM t)
    ),
    'portal_conversation', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'id', m.id, 'direction', m.direction, 'sender_type', m.sender_type,
        'content_text', m.content_text, 'attachments', m.attachments,
        'metadata', m.metadata, 'created_at', m.created_at
      ) ORDER BY m.created_at)
      FROM inbox_messages m WHERE m.conversation_id = (SELECT id FROM conv)
    ), '[]'::jsonb),
    'portal_activity', COALESCE((
      SELECT jsonb_agg(to_jsonb(x) ORDER BY x.created_at) FROM (
        SELECT pal.id, pal.event_type, pal.event_data, pal.page_url, pal.created_at, pal.session_id
        FROM portal_activity_log pal
        WHERE pal.organization_id = (SELECT organization_id FROM t)
          AND pal.user_email = (SELECT requester_email FROM t)
        ORDER BY pal.created_at ASC
        LIMIT 100
      ) x
    ), '[]'::jsonb)
  ) END;
$$;

-- ---------------------------------------------------------------------------
-- get_org_selector: the topbar organization switcher, in one call (it ran
-- auth.getUser + 3 queries + one COUNT per organization on every page).
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_org_selector()
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public
AS $$
  WITH a AS (
    SELECT id, tenant_id, role FROM agents
    WHERE user_id = (SELECT auth.uid()) LIMIT 1
  ),
  is_client AS (
    SELECT NOT EXISTS (SELECT 1 FROM a) OR (SELECT role FROM a) = 'readonly' AS v
  ),
  -- organization_users ... .eq('is_active', true).maybeSingle(): one row, else none
  ou_org AS (
    SELECT CASE WHEN count(*) = 1 THEN min(organization_id::text)::uuid END AS organization_id
    FROM organization_users
    WHERE user_id = (SELECT auth.uid()) AND is_active = true
  ),
  linked AS (
    SELECT organization_id FROM agent_organizations WHERE agent_id = (SELECT id FROM a)
  ),
  client_orgs AS (
    -- Portal membership first, then any agent_organizations links.
    SELECT o.id, o.name, o.slug, 0 AS ord FROM organizations o
    WHERE o.id = (SELECT organization_id FROM ou_org)
    UNION
    SELECT o.id, o.name, o.slug, 1 AS ord FROM organizations o
    WHERE o.id IN (SELECT organization_id FROM linked)
      AND o.id IS DISTINCT FROM (SELECT organization_id FROM ou_org)
  ),
  staff_orgs AS (
    SELECT o.id, o.name, o.slug,
      (SELECT count(*) FROM tickets tk WHERE tk.organization_id = o.id) AS ticket_count
    FROM organizations o
    WHERE o.tenant_id = (SELECT tenant_id FROM a)
      AND o.is_active = true
      AND (NOT EXISTS (SELECT 1 FROM linked) OR o.id IN (SELECT organization_id FROM linked))
  )
  SELECT CASE
    WHEN (SELECT auth.uid()) IS NULL THEN NULL
    WHEN (SELECT v FROM is_client) THEN jsonb_build_object(
      'is_client', true,
      'orgs', COALESCE((
        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name, 'slug', slug, 'ticket_count', 0) ORDER BY ord)
        FROM client_orgs
      ), '[]'::jsonb)
    )
    ELSE jsonb_build_object(
      'is_client', false,
      'orgs', COALESCE((
        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name, 'slug', slug, 'ticket_count', ticket_count) ORDER BY name)
        FROM staff_orgs
      ), '[]'::jsonb)
    )
  END;
$$;

REVOKE ALL ON FUNCTION public.get_home_context() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.get_ticket_detail(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.get_org_selector() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_home_context() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_ticket_detail(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_org_selector() TO authenticated;

COMMIT;
