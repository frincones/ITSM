-- 00090_rls_initplan_helpers.sql
--
-- Why: every RLS policy called get_current_tenant_id(), is_staff_agent() and
-- auth.uid() bare, so Postgres re-ran them once per row. On /home/tickets that
-- is 808 evaluations of is_staff_agent() to show 50 rows (~275 ms cold,
-- 15 ms warm). Wrapping each call in (SELECT ...) turns it into an InitPlan
-- that runs once per statement (measured: 15 ms -> 3 ms warm on prod data).
--
-- What: ALTER POLICY on 350 policies, regenerated from the live pg_policies
-- definitions on 2026-12-18. Only the three row-independent helpers are
-- wrapped; row-dependent checks such as has_org_access(organization_id) are
-- untouched, so who-can-see-what does not change.
--
-- Reverse: re-run the same ALTER POLICY statements with the bare calls (the
-- pre-change definitions are in git history of this file's generator input).

BEGIN;
ALTER POLICY "capacity_select" ON "public"."agent_capacity"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "capacity_write" ON "public"."agent_capacity"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())))
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "agent_organizations_delete" ON "public"."agent_organizations"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "agent_organizations_insert" ON "public"."agent_organizations"
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "agent_organizations_select" ON "public"."agent_organizations"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND ((SELECT public.is_staff_agent()) OR has_org_access(organization_id))));

ALTER POLICY "agent_organizations_update" ON "public"."agent_organizations"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "time_off_select" ON "public"."agent_time_off"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "time_off_write" ON "public"."agent_time_off"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())))
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "agents_delete" ON "public"."agents"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "agents_insert" ON "public"."agents"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "agents_select" ON "public"."agents"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "agents_update" ON "public"."agents"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ai_agents_delete" ON "public"."ai_agents"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ai_agents_insert" ON "public"."ai_agents"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ai_agents_select" ON "public"."ai_agents"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ai_agents_update" ON "public"."ai_agents"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ai_insights_insert" ON "public"."ai_dashboard_insights"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ai_insights_select" ON "public"."ai_dashboard_insights"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND ((SELECT public.is_staff_agent()) OR has_org_access(organization_id))));

ALTER POLICY "ai_perf_insert" ON "public"."ai_performance_metrics"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ai_perf_select" ON "public"."ai_performance_metrics"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "api_keys_delete" ON "public"."api_keys"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "api_keys_insert" ON "public"."api_keys"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "api_keys_select" ON "public"."api_keys"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "api_keys_update" ON "public"."api_keys"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "asset_assignments_delete" ON "public"."asset_assignments"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "asset_assignments_insert" ON "public"."asset_assignments"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "asset_assignments_select" ON "public"."asset_assignments"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "asset_assignments_update" ON "public"."asset_assignments"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "asset_types_delete" ON "public"."asset_types"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "asset_types_insert" ON "public"."asset_types"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "asset_types_select" ON "public"."asset_types"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "asset_types_update" ON "public"."asset_types"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "assets_delete" ON "public"."assets"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "assets_insert" ON "public"."assets"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "assets_select" ON "public"."assets"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "assets_update" ON "public"."assets"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "audit_logs_delete" ON "public"."audit_logs"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "audit_logs_insert" ON "public"."audit_logs"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "audit_logs_select" ON "public"."audit_logs"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "audit_logs_update" ON "public"."audit_logs"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "billing_plans_select" ON "public"."billing_plans"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND ((SELECT public.is_staff_agent()) OR has_org_access(organization_id))));

ALTER POLICY "billing_plans_write" ON "public"."billing_plans"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = 'admin'::agent_role))))))
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = 'admin'::agent_role))))));

ALTER POLICY "calendar_holidays_delete" ON "public"."calendar_holidays"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "calendar_holidays_insert" ON "public"."calendar_holidays"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "calendar_holidays_select" ON "public"."calendar_holidays"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "calendar_holidays_update" ON "public"."calendar_holidays"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "calendar_schedules_delete" ON "public"."calendar_schedules"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "calendar_schedules_insert" ON "public"."calendar_schedules"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "calendar_schedules_select" ON "public"."calendar_schedules"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "calendar_schedules_update" ON "public"."calendar_schedules"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "calendars_delete" ON "public"."calendars"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "calendars_insert" ON "public"."calendars"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "calendars_select" ON "public"."calendars"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "calendars_update" ON "public"."calendars"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "categories_delete" ON "public"."categories"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "categories_insert" ON "public"."categories"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "categories_select" ON "public"."categories"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "categories_update" ON "public"."categories"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "change_costs_delete" ON "public"."change_costs"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "change_costs_insert" ON "public"."change_costs"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "change_costs_select" ON "public"."change_costs"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "change_costs_update" ON "public"."change_costs"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "change_tasks_delete" ON "public"."change_tasks"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "change_tasks_insert" ON "public"."change_tasks"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "change_tasks_select" ON "public"."change_tasks"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "change_tasks_update" ON "public"."change_tasks"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "cv_delete" ON "public"."change_validations"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "cv_insert" ON "public"."change_validations"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "cv_select" ON "public"."change_validations"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "cv_update" ON "public"."change_validations"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "changes_delete" ON "public"."changes"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "changes_insert" ON "public"."changes"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "changes_select" ON "public"."changes"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (deleted_at IS NULL)));

ALTER POLICY "changes_update" ON "public"."changes"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "contacts_delete" ON "public"."contacts"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "contacts_insert" ON "public"."contacts"
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "contacts_select" ON "public"."contacts"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND ((SELECT public.is_staff_agent()) OR has_org_access(organization_id))));

ALTER POLICY "contacts_update" ON "public"."contacts"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "daily_metrics_delete" ON "public"."daily_metrics"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "daily_metrics_insert" ON "public"."daily_metrics"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "daily_metrics_select" ON "public"."daily_metrics"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "daily_metrics_update" ON "public"."daily_metrics"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "cycle_history_select" ON "public"."delivery_cycle_history"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM tickets t
  WHERE ((t.id = delivery_cycle_history.ticket_id) AND ((SELECT public.is_staff_agent()) OR has_org_access(t.organization_id)))))));

ALTER POLICY "delivery_cycles_select" ON "public"."delivery_cycles"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM projects p
  WHERE ((p.id = delivery_cycles.project_id) AND ((SELECT public.is_staff_agent()) OR has_org_access(p.organization_id)))))));

ALTER POLICY "delivery_cycles_write" ON "public"."delivery_cycles"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())))
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "delivery_phases_select" ON "public"."delivery_phases"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "delivery_phases_write" ON "public"."delivery_phases"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = 'admin'::agent_role))))))
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = 'admin'::agent_role))))));

ALTER POLICY "effort_conversion_select" ON "public"."effort_conversion"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "effort_conversion_write" ON "public"."effort_conversion"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = 'admin'::agent_role))))))
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = 'admin'::agent_role))))));

ALTER POLICY "form_destinations_delete" ON "public"."form_destinations"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "form_destinations_insert" ON "public"."form_destinations"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "form_destinations_select" ON "public"."form_destinations"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "form_destinations_update" ON "public"."form_destinations"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "form_questions_delete" ON "public"."form_questions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "form_questions_insert" ON "public"."form_questions"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "form_questions_select" ON "public"."form_questions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "form_questions_update" ON "public"."form_questions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "form_sections_delete" ON "public"."form_sections"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "form_sections_insert" ON "public"."form_sections"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "form_sections_select" ON "public"."form_sections"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "form_sections_update" ON "public"."form_sections"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "form_submissions_delete" ON "public"."form_submissions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "form_submissions_insert" ON "public"."form_submissions"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "form_submissions_select" ON "public"."form_submissions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "form_submissions_update" ON "public"."form_submissions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "forms_delete" ON "public"."forms"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "forms_insert" ON "public"."forms"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "forms_select" ON "public"."forms"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "forms_update" ON "public"."forms"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "groups_delete" ON "public"."groups"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "groups_insert" ON "public"."groups"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "groups_select" ON "public"."groups"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "groups_update" ON "public"."groups"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "inbox_channels_delete" ON "public"."inbox_channels"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "inbox_channels_insert" ON "public"."inbox_channels"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "inbox_channels_select" ON "public"."inbox_channels"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "inbox_channels_update" ON "public"."inbox_channels"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "inbox_conversations_delete" ON "public"."inbox_conversations"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "inbox_conversations_insert" ON "public"."inbox_conversations"
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "inbox_conversations_select" ON "public"."inbox_conversations"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND ((SELECT public.is_staff_agent()) OR has_org_access(organization_id))));

ALTER POLICY "inbox_conversations_update" ON "public"."inbox_conversations"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "inbox_messages_delete" ON "public"."inbox_messages"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "inbox_messages_insert" ON "public"."inbox_messages"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "inbox_messages_select" ON "public"."inbox_messages"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "inbox_messages_update" ON "public"."inbox_messages"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "kb_article_feedback_delete" ON "public"."kb_article_feedback"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "kb_article_feedback_insert" ON "public"."kb_article_feedback"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "kb_article_feedback_select" ON "public"."kb_article_feedback"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "kb_article_feedback_update" ON "public"."kb_article_feedback"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "kb_article_revisions_delete" ON "public"."kb_article_revisions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "kb_article_revisions_insert" ON "public"."kb_article_revisions"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "kb_article_revisions_select" ON "public"."kb_article_revisions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "kb_article_revisions_update" ON "public"."kb_article_revisions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "kb_articles_delete" ON "public"."kb_articles"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "kb_articles_insert" ON "public"."kb_articles"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "kb_articles_select" ON "public"."kb_articles"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND ((SELECT public.is_staff_agent()) OR (is_public = true))));

ALTER POLICY "kb_articles_update" ON "public"."kb_articles"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "kb_categories_delete" ON "public"."kb_categories"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "kb_categories_insert" ON "public"."kb_categories"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "kb_categories_select" ON "public"."kb_categories"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "kb_categories_update" ON "public"."kb_categories"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "knowledge_documents_delete" ON "public"."knowledge_documents"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "knowledge_documents_insert" ON "public"."knowledge_documents"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "knowledge_documents_select" ON "public"."knowledge_documents"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "knowledge_documents_update" ON "public"."knowledge_documents"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "knowledge_embeddings_delete" ON "public"."knowledge_embeddings"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "knowledge_embeddings_insert" ON "public"."knowledge_embeddings"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "knowledge_embeddings_select" ON "public"."knowledge_embeddings"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "knowledge_embeddings_update" ON "public"."knowledge_embeddings"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "mcp_audit_select" ON "public"."mcp_audit_log"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "notification_queue_delete" ON "public"."notification_queue"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "notification_queue_insert" ON "public"."notification_queue"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "notification_queue_select" ON "public"."notification_queue"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "notification_queue_update" ON "public"."notification_queue"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "notification_templates_delete" ON "public"."notification_templates"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "notification_templates_insert" ON "public"."notification_templates"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "notification_templates_select" ON "public"."notification_templates"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "notification_templates_update" ON "public"."notification_templates"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "notifications_delete" ON "public"."notifications"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (user_id = (SELECT auth.uid()))));

ALTER POLICY "notifications_insert" ON "public"."notifications"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "notifications_select" ON "public"."notifications"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (user_id = (SELECT auth.uid()))));

ALTER POLICY "notifications_update" ON "public"."notifications"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (user_id = (SELECT auth.uid()))));

ALTER POLICY "nps_surveys_select" ON "public"."nps_surveys"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND ((SELECT public.is_staff_agent()) OR has_org_access(organization_id))));

ALTER POLICY "oauth_clients_select" ON "public"."oauth_clients"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "oauth_tokens_revoke" ON "public"."oauth_tokens"
  USING ((user_id = (SELECT auth.uid())));

ALTER POLICY "oauth_tokens_select" ON "public"."oauth_tokens"
  USING ((user_id = (SELECT auth.uid())));

ALTER POLICY "ola_level_actions_delete" ON "public"."ola_level_actions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ola_level_actions_insert" ON "public"."ola_level_actions"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ola_level_actions_select" ON "public"."ola_level_actions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ola_level_actions_update" ON "public"."ola_level_actions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ola_levels_delete" ON "public"."ola_levels"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ola_levels_insert" ON "public"."ola_levels"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ola_levels_select" ON "public"."ola_levels"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ola_levels_update" ON "public"."ola_levels"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "olas_delete" ON "public"."olas"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "olas_insert" ON "public"."olas"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "olas_select" ON "public"."olas"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "olas_update" ON "public"."olas"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "support_contracts_select" ON "public"."organization_support_contracts"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND ((EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = ANY (ARRAY['admin'::agent_role, 'supervisor'::agent_role, 'agent'::agent_role]))))) OR (organization_id IN ( SELECT ou.organization_id
   FROM organization_users ou
  WHERE ((ou.user_id = (SELECT auth.uid())) AND (ou.is_active = true)))))));

ALTER POLICY "support_contracts_write" ON "public"."organization_support_contracts"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = 'admin'::agent_role))))))
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = 'admin'::agent_role))))));

ALTER POLICY "organization_users_delete" ON "public"."organization_users"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "organization_users_insert" ON "public"."organization_users"
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "organization_users_select" ON "public"."organization_users"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND ((SELECT public.is_staff_agent()) OR has_org_access(organization_id))));

ALTER POLICY "organization_users_update" ON "public"."organization_users"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "organizations_delete" ON "public"."organizations"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "organizations_insert" ON "public"."organizations"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "organizations_select" ON "public"."organizations"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "organizations_update" ON "public"."organizations"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "partner_agents_delete" ON "public"."partner_agents"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "partner_agents_insert" ON "public"."partner_agents"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "partner_agents_select" ON "public"."partner_agents"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "partner_agents_update" ON "public"."partner_agents"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "partners_delete" ON "public"."partners"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "partners_insert" ON "public"."partners"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "partners_select" ON "public"."partners"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "partners_update" ON "public"."partners"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "phase_sla_targets_select" ON "public"."phase_sla_targets"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND ((SELECT public.is_staff_agent()) OR (organization_id IS NULL) OR has_org_access(organization_id))));

ALTER POLICY "phase_sla_targets_write" ON "public"."phase_sla_targets"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = 'admin'::agent_role))))))
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = 'admin'::agent_role))))));

ALTER POLICY "phase_waits_select" ON "public"."phase_waits"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM tickets t
  WHERE ((t.id = phase_waits.ticket_id) AND ((SELECT public.is_staff_agent()) OR has_org_access(t.organization_id)))))));

ALTER POLICY "phase_waits_write" ON "public"."phase_waits"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())))
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "portal_activity_log_insert" ON "public"."portal_activity_log"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "portal_activity_log_select" ON "public"."portal_activity_log"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "problem_tasks_delete" ON "public"."problem_tasks"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "problem_tasks_insert" ON "public"."problem_tasks"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "problem_tasks_select" ON "public"."problem_tasks"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "problem_tasks_update" ON "public"."problem_tasks"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ptl_delete" ON "public"."problem_ticket_links"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ptl_insert" ON "public"."problem_ticket_links"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ptl_select" ON "public"."problem_ticket_links"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ptl_update" ON "public"."problem_ticket_links"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "problems_delete" ON "public"."problems"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "problems_insert" ON "public"."problems"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "problems_select" ON "public"."problems"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (deleted_at IS NULL)));

ALTER POLICY "problems_update" ON "public"."problems"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "profiles_delete" ON "public"."profiles"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (is_system = false)));

ALTER POLICY "profiles_insert" ON "public"."profiles"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "profiles_select" ON "public"."profiles"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "profiles_update" ON "public"."profiles"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "project_members_delete" ON "public"."project_members"
  USING ((EXISTS ( SELECT 1
   FROM projects p
  WHERE ((p.id = project_members.project_id) AND (p.tenant_id = (SELECT public.get_current_tenant_id()))))));

ALTER POLICY "project_members_insert" ON "public"."project_members"
  WITH CHECK ((EXISTS ( SELECT 1
   FROM projects p
  WHERE ((p.id = project_members.project_id) AND (p.tenant_id = (SELECT public.get_current_tenant_id()))))));

ALTER POLICY "project_members_select" ON "public"."project_members"
  USING ((EXISTS ( SELECT 1
   FROM projects p
  WHERE ((p.id = project_members.project_id) AND (p.tenant_id = (SELECT public.get_current_tenant_id()))))));

ALTER POLICY "project_members_update" ON "public"."project_members"
  USING ((EXISTS ( SELECT 1
   FROM projects p
  WHERE ((p.id = project_members.project_id) AND (p.tenant_id = (SELECT public.get_current_tenant_id()))))));

ALTER POLICY "project_tasks_delete" ON "public"."project_tasks"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = 'admin'::agent_role))))));

ALTER POLICY "project_tasks_insert" ON "public"."project_tasks"
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = ANY (ARRAY['admin'::agent_role, 'supervisor'::agent_role, 'agent'::agent_role])))))));

ALTER POLICY "project_tasks_select" ON "public"."project_tasks"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM projects p
  WHERE ((p.id = project_tasks.project_id) AND ((EXISTS ( SELECT 1
           FROM agents a
          WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = ANY (ARRAY['admin'::agent_role, 'supervisor'::agent_role, 'agent'::agent_role]))))) OR (p.organization_id IN ( SELECT ou.organization_id
           FROM organization_users ou
          WHERE ((ou.user_id = (SELECT auth.uid())) AND (ou.is_active = true))))))))));

ALTER POLICY "project_tasks_update" ON "public"."project_tasks"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = ANY (ARRAY['admin'::agent_role, 'supervisor'::agent_role, 'agent'::agent_role])))))));

ALTER POLICY "projects_delete" ON "public"."projects"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = 'admin'::agent_role))))));

ALTER POLICY "projects_insert" ON "public"."projects"
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = ANY (ARRAY['admin'::agent_role, 'supervisor'::agent_role, 'agent'::agent_role])))))));

ALTER POLICY "projects_select" ON "public"."projects"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND ((EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = ANY (ARRAY['admin'::agent_role, 'supervisor'::agent_role, 'agent'::agent_role]))))) OR (organization_id IN ( SELECT ou.organization_id
   FROM organization_users ou
  WHERE ((ou.user_id = (SELECT auth.uid())) AND (ou.is_active = true)))))));

ALTER POLICY "projects_update" ON "public"."projects"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = ANY (ARRAY['admin'::agent_role, 'supervisor'::agent_role, 'agent'::agent_role])))))));

ALTER POLICY "response_templates_insert" ON "public"."response_templates"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "response_templates_select" ON "public"."response_templates"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "rule_actions_delete" ON "public"."rule_actions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "rule_actions_insert" ON "public"."rule_actions"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "rule_actions_select" ON "public"."rule_actions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "rule_actions_update" ON "public"."rule_actions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "rule_conditions_delete" ON "public"."rule_conditions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "rule_conditions_insert" ON "public"."rule_conditions"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "rule_conditions_select" ON "public"."rule_conditions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "rule_conditions_update" ON "public"."rule_conditions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "rule_execution_logs_delete" ON "public"."rule_execution_logs"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "rule_execution_logs_insert" ON "public"."rule_execution_logs"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "rule_execution_logs_select" ON "public"."rule_execution_logs"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "rule_execution_logs_update" ON "public"."rule_execution_logs"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "rules_delete" ON "public"."rules"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "rules_insert" ON "public"."rules"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "rules_select" ON "public"."rules"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "rules_update" ON "public"."rules"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "service_catalogs_delete" ON "public"."service_catalogs"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "service_catalogs_insert" ON "public"."service_catalogs"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "service_catalogs_select" ON "public"."service_catalogs"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "service_catalogs_update" ON "public"."service_catalogs"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "services_delete" ON "public"."services"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "services_insert" ON "public"."services"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "services_select" ON "public"."services"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "services_update" ON "public"."services"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "sla_level_actions_delete" ON "public"."sla_level_actions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "sla_level_actions_insert" ON "public"."sla_level_actions"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "sla_level_actions_select" ON "public"."sla_level_actions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "sla_level_actions_update" ON "public"."sla_level_actions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "sla_levels_delete" ON "public"."sla_levels"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "sla_levels_insert" ON "public"."sla_levels"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "sla_levels_select" ON "public"."sla_levels"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "sla_levels_update" ON "public"."sla_levels"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "slas_delete" ON "public"."slas"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "slas_insert" ON "public"."slas"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "slas_select" ON "public"."slas"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "slas_update" ON "public"."slas"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "support_contract_targets_select" ON "public"."support_contract_targets"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (contract_id IN ( SELECT organization_support_contracts.id
   FROM organization_support_contracts))));

ALTER POLICY "support_contract_targets_write" ON "public"."support_contract_targets"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = 'admin'::agent_role))))))
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = 'admin'::agent_role))))));

ALTER POLICY "cycle_closures_select" ON "public"."support_cycle_closures"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND ((EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = ANY (ARRAY['admin'::agent_role, 'supervisor'::agent_role, 'agent'::agent_role]))))) OR (organization_id IN ( SELECT ou.organization_id
   FROM organization_users ou
  WHERE ((ou.user_id = (SELECT auth.uid())) AND (ou.is_active = true)))))));

ALTER POLICY "cycle_closures_write" ON "public"."support_cycle_closures"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = 'admin'::agent_role))))))
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = 'admin'::agent_role))))));

ALTER POLICY "support_plans_select" ON "public"."support_plans"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "support_plans_write" ON "public"."support_plans"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = 'admin'::agent_role))))))
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = 'admin'::agent_role))))));

ALTER POLICY "tenants_delete" ON "public"."tenants"
  USING ((id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "tenants_insert" ON "public"."tenants"
  WITH CHECK ((id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "tenants_select" ON "public"."tenants"
  USING ((id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "tenants_update" ON "public"."tenants"
  USING ((id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_attachments_delete" ON "public"."ticket_attachments"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_attachments_insert" ON "public"."ticket_attachments"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_attachments_select" ON "public"."ticket_attachments"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_attachments_update" ON "public"."ticket_attachments"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_costs_insert" ON "public"."ticket_costs"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_costs_select" ON "public"."ticket_costs"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "staff_delete_ticket_followers" ON "public"."ticket_followers"
  USING ((tenant_id IN ( SELECT agents.tenant_id
   FROM agents
  WHERE ((agents.user_id = (SELECT auth.uid())) AND (agents.is_active = true) AND (agents.role = ANY (ARRAY['admin'::agent_role, 'supervisor'::agent_role, 'agent'::agent_role]))))));

ALTER POLICY "staff_write_ticket_followers" ON "public"."ticket_followers"
  WITH CHECK ((tenant_id IN ( SELECT agents.tenant_id
   FROM agents
  WHERE ((agents.user_id = (SELECT auth.uid())) AND (agents.is_active = true) AND (agents.role = ANY (ARRAY['admin'::agent_role, 'supervisor'::agent_role, 'agent'::agent_role]))))));

ALTER POLICY "tenant_read_ticket_followers" ON "public"."ticket_followers"
  USING ((tenant_id IN ( SELECT agents.tenant_id
   FROM agents
  WHERE ((agents.user_id = (SELECT auth.uid())) AND (agents.is_active = true)))));

ALTER POLICY "ticket_followups_insert" ON "public"."ticket_followups"
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM tickets t
  WHERE ((t.id = ticket_followups.ticket_id) AND (t.deleted_at IS NULL) AND ((SELECT public.is_staff_agent()) OR has_org_access(t.organization_id)))))));

ALTER POLICY "ticket_followups_select" ON "public"."ticket_followups"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM tickets t
  WHERE ((t.id = ticket_followups.ticket_id) AND (t.deleted_at IS NULL) AND ((SELECT public.is_staff_agent()) OR has_org_access(t.organization_id)))))));

ALTER POLICY "ticket_metrics_delete" ON "public"."ticket_metrics"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_metrics_insert" ON "public"."ticket_metrics"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_metrics_select" ON "public"."ticket_metrics"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_metrics_update" ON "public"."ticket_metrics"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_partner_assignments_delete" ON "public"."ticket_partner_assignments"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_partner_assignments_insert" ON "public"."ticket_partner_assignments"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_partner_assignments_select" ON "public"."ticket_partner_assignments"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_partner_assignments_update" ON "public"."ticket_partner_assignments"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_phase_log_select" ON "public"."ticket_phase_log"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (EXISTS ( SELECT 1
   FROM tickets t
  WHERE ((t.id = ticket_phase_log.ticket_id) AND ((SELECT public.is_staff_agent()) OR has_org_access(t.organization_id)))))));

ALTER POLICY "ticket_recurrents_insert" ON "public"."ticket_recurrents"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_recurrents_select" ON "public"."ticket_recurrents"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_recurrents_update" ON "public"."ticket_recurrents"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_relations_insert" ON "public"."ticket_relations"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_relations_select" ON "public"."ticket_relations"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_satisfactions_insert" ON "public"."ticket_satisfactions"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_satisfactions_select" ON "public"."ticket_satisfactions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_solutions_insert" ON "public"."ticket_solutions"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_solutions_select" ON "public"."ticket_solutions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "status_history_select" ON "public"."ticket_status_history"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND ((EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = ANY (ARRAY['admin'::agent_role, 'supervisor'::agent_role, 'agent'::agent_role]))))) OR (organization_id IN ( SELECT ou.organization_id
   FROM organization_users ou
  WHERE ((ou.user_id = (SELECT auth.uid())) AND (ou.is_active = true)))) OR (organization_id IN ( SELECT ao.organization_id
   FROM (agent_organizations ao
     JOIN agents a ON ((a.id = ao.agent_id)))
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true)))))));

ALTER POLICY "ticket_tasks_delete" ON "public"."ticket_tasks"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_tasks_insert" ON "public"."ticket_tasks"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_tasks_select" ON "public"."ticket_tasks"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_tasks_update" ON "public"."ticket_tasks"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_templates_delete" ON "public"."ticket_templates"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_templates_insert" ON "public"."ticket_templates"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_templates_select" ON "public"."ticket_templates"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_templates_update" ON "public"."ticket_templates"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "type_history_select" ON "public"."ticket_type_history"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND ((EXISTS ( SELECT 1
   FROM agents a
  WHERE ((a.user_id = (SELECT auth.uid())) AND (a.is_active = true) AND (a.role = ANY (ARRAY['admin'::agent_role, 'supervisor'::agent_role, 'agent'::agent_role]))))) OR (organization_id IN ( SELECT ou.organization_id
   FROM organization_users ou
  WHERE ((ou.user_id = (SELECT auth.uid())) AND (ou.is_active = true)))))));

ALTER POLICY "ticket_validations_insert" ON "public"."ticket_validations"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_validations_select" ON "public"."ticket_validations"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "ticket_validations_update" ON "public"."ticket_validations"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "tickets_delete" ON "public"."tickets"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (SELECT public.is_staff_agent())));

ALTER POLICY "tickets_insert" ON "public"."tickets"
  WITH CHECK (((tenant_id = (SELECT public.get_current_tenant_id())) AND ((SELECT public.is_staff_agent()) OR has_org_access(organization_id))));

ALTER POLICY "tickets_select" ON "public"."tickets"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (deleted_at IS NULL) AND ((SELECT public.is_staff_agent()) OR has_org_access(organization_id))));

ALTER POLICY "tickets_update" ON "public"."tickets"
  USING (((tenant_id = (SELECT public.get_current_tenant_id())) AND (deleted_at IS NULL) AND ((SELECT public.is_staff_agent()) OR has_org_access(organization_id))));

ALTER POLICY "webhook_logs_delete" ON "public"."webhook_logs"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "webhook_logs_insert" ON "public"."webhook_logs"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "webhook_logs_select" ON "public"."webhook_logs"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "webhook_logs_update" ON "public"."webhook_logs"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "webhooks_delete" ON "public"."webhooks"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "webhooks_insert" ON "public"."webhooks"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "webhooks_select" ON "public"."webhooks"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "webhooks_update" ON "public"."webhooks"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "workflow_executions_delete" ON "public"."workflow_executions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "workflow_executions_insert" ON "public"."workflow_executions"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "workflow_executions_select" ON "public"."workflow_executions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "workflow_executions_update" ON "public"."workflow_executions"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "workflow_step_logs_delete" ON "public"."workflow_step_logs"
  USING ((EXISTS ( SELECT 1
   FROM workflow_executions we
  WHERE ((we.id = workflow_step_logs.execution_id) AND (we.tenant_id = (SELECT public.get_current_tenant_id()))))));

ALTER POLICY "workflow_step_logs_insert" ON "public"."workflow_step_logs"
  WITH CHECK ((EXISTS ( SELECT 1
   FROM workflow_executions we
  WHERE ((we.id = workflow_step_logs.execution_id) AND (we.tenant_id = (SELECT public.get_current_tenant_id()))))));

ALTER POLICY "workflow_step_logs_select" ON "public"."workflow_step_logs"
  USING ((EXISTS ( SELECT 1
   FROM workflow_executions we
  WHERE ((we.id = workflow_step_logs.execution_id) AND (we.tenant_id = (SELECT public.get_current_tenant_id()))))));

ALTER POLICY "workflow_step_logs_update" ON "public"."workflow_step_logs"
  USING ((EXISTS ( SELECT 1
   FROM workflow_executions we
  WHERE ((we.id = workflow_step_logs.execution_id) AND (we.tenant_id = (SELECT public.get_current_tenant_id()))))));

ALTER POLICY "workflow_steps_delete" ON "public"."workflow_steps"
  USING ((EXISTS ( SELECT 1
   FROM workflows w
  WHERE ((w.id = workflow_steps.workflow_id) AND (w.tenant_id = (SELECT public.get_current_tenant_id()))))));

ALTER POLICY "workflow_steps_insert" ON "public"."workflow_steps"
  WITH CHECK ((EXISTS ( SELECT 1
   FROM workflows w
  WHERE ((w.id = workflow_steps.workflow_id) AND (w.tenant_id = (SELECT public.get_current_tenant_id()))))));

ALTER POLICY "workflow_steps_select" ON "public"."workflow_steps"
  USING ((EXISTS ( SELECT 1
   FROM workflows w
  WHERE ((w.id = workflow_steps.workflow_id) AND (w.tenant_id = (SELECT public.get_current_tenant_id()))))));

ALTER POLICY "workflow_steps_update" ON "public"."workflow_steps"
  USING ((EXISTS ( SELECT 1
   FROM workflows w
  WHERE ((w.id = workflow_steps.workflow_id) AND (w.tenant_id = (SELECT public.get_current_tenant_id()))))));

ALTER POLICY "workflows_delete" ON "public"."workflows"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "workflows_insert" ON "public"."workflows"
  WITH CHECK ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "workflows_select" ON "public"."workflows"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "workflows_update" ON "public"."workflows"
  USING ((tenant_id = (SELECT public.get_current_tenant_id())));

ALTER POLICY "listen own notifications" ON "realtime"."messages"
  USING (((extension = 'broadcast'::text) AND (realtime.topic() = ('notifications:'::text || ((SELECT auth.uid()))::text))));

ALTER POLICY "listen visible ticket timeline" ON "realtime"."messages"
  USING (((extension = 'broadcast'::text) AND (realtime.topic() ~ '^ticket:[0-9a-f-]{36}(:internal)?$'::text) AND ((realtime.topic() !~~ '%:internal'::text) OR (SELECT public.is_staff_agent())) AND (EXISTS ( SELECT 1
   FROM tickets t
  WHERE ((t.id)::text = SUBSTRING(realtime.topic() FROM 8 FOR 36))))));

-- Verification: should return 0 rows.
-- select tablename, policyname from pg_policies
--  where schemaname in ('public','realtime')
--    and (coalesce(qual,'')||coalesce(with_check,'')) ~ '(?<!SELECT )(get_current_tenant_id|is_staff_agent|auth\.uid)\(\)';

COMMIT;
