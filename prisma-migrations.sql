CREATE TABLE IF NOT EXISTS public."_prisma_migrations" (
    "id" VARCHAR(36) PRIMARY KEY NOT NULL,
    "checksum" VARCHAR(64) NOT NULL,
    "finished_at" TIMESTAMPTZ,
    "migration_name" VARCHAR(255) NOT NULL,
    "logs" TEXT,
    "rolled_back_at" TIMESTAMPTZ,
    "started_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "applied_steps_count" INTEGER NOT NULL DEFAULT 1
);

ALTER TABLE public."_prisma_migrations"
    ADD COLUMN IF NOT EXISTS "applied_steps_count" INTEGER;

ALTER TABLE public."_prisma_migrations"
    ALTER COLUMN "applied_steps_count" SET DEFAULT 1;

UPDATE public."_prisma_migrations"
SET "applied_steps_count" = 1
WHERE "applied_steps_count" IS NULL;

INSERT INTO public."_prisma_migrations"
    ("id", "checksum", "finished_at", "migration_name", "started_at", "applied_steps_count")
VALUES
    (MD5('20260820203531_init'), MD5('20260820203531_init'), NOW(), '20260820203531_init', NOW(), 1),
    (MD5('20260821203013_catalog_item_slug_is_identity'), MD5('20260821203013_catalog_item_slug_is_identity'), NOW(), '20260821203013_catalog_item_slug_is_identity', NOW(), 1),
    (MD5('20260826093000_local_magic_link_auth'), MD5('20260826093000_local_magic_link_auth'), NOW(), '20260826093000_local_magic_link_auth', NOW(), 1),
    (MD5('20260826153000_deterministic_catalog_item_ids'), MD5('20260826153000_deterministic_catalog_item_ids'), NOW(), '20260826153000_deterministic_catalog_item_ids', NOW(), 1),
    (MD5('20260827180000_catalog_item_bundled_skills'), MD5('20260827180000_catalog_item_bundled_skills'), NOW(), '20260827180000_catalog_item_bundled_skills', NOW(), 1),
    (MD5('20260828144750_catalog_item_track_and_phase'), MD5('20260828144750_catalog_item_track_and_phase'), NOW(), '20260828144750_catalog_item_track_and_phase', NOW(), 1),
    (MD5('20260828152557_featured_items'), MD5('20260828152557_featured_items'), NOW(), '20260828152557_featured_items', NOW(), 1),
    (MD5('20260901140702_add_use_cases'), MD5('20260901140702_add_use_cases'), NOW(), '20260901140702_add_use_cases', NOW(), 1),
    (MD5('20260903145321_remove_catalog_item_kind'), MD5('20260903145321_remove_catalog_item_kind'), NOW(), '20260903145321_remove_catalog_item_kind', NOW(), 1),
    (MD5('20260903171843_add_agent_detail_fields'), MD5('20260903171843_add_agent_detail_fields'), NOW(), '20260903171843_add_agent_detail_fields', NOW(), 1),
    (MD5('20260903183453_add_recommended_models'), MD5('20260903183453_add_recommended_models'), NOW(), '20260903183453_add_recommended_models', NOW(), 1),
    (MD5('20260903192902_add_permissions_access'), MD5('20260903192902_add_permissions_access'), NOW(), '20260903192902_add_permissions_access', NOW(), 1),
    (MD5('20260904132433_capabilities_as_json'), MD5('20260904132433_capabilities_as_json'), NOW(), '20260904132433_capabilities_as_json', NOW(), 1),
    (MD5('20260904191134_add_how_it_works'), MD5('20260904191134_add_how_it_works'), NOW(), '20260904191134_add_how_it_works', NOW(), 1),
    (MD5('20260904193738_add_usage_events'), MD5('20260904193738_add_usage_events'), NOW(), '20260904193738_add_usage_events', NOW(), 1),
    (MD5('20260904210259_add_reviews'), MD5('20260904210259_add_reviews'), NOW(), '20260904210259_add_reviews', NOW(), 1),
    (MD5('20260910180000_content_to_object_store'), MD5('20260910180000_content_to_object_store'), NOW(), '20260910180000_content_to_object_store', NOW(), 1),
    (MD5('20260911120000_reviewer_role'), MD5('20260911120000_reviewer_role'), NOW(), '20260911120000_reviewer_role', NOW(), 1),
    (MD5('20260911150846_add_custom_attributes'), MD5('20260911150846_add_custom_attributes'), NOW(), '20260911150846_add_custom_attributes', NOW(), 1),
    (MD5('20260914120000_submissions'), MD5('20260914120000_submissions'), NOW(), '20260914120000_submissions', NOW(), 1),
    (MD5('20260914180000_submission_webhook_events'), MD5('20260914180000_submission_webhook_events'), NOW(), '20260914180000_submission_webhook_events', NOW(), 1),
    (MD5('20260916120000_surface_rovo'), MD5('20260916120000_surface_rovo'), NOW(), '20260916120000_surface_rovo', NOW(), 1),
    (MD5('20260916140000_surface_copilot_split'), MD5('20260916140000_surface_copilot_split'), NOW(), '20260916140000_surface_copilot_split', NOW(), 1),
    (MD5('20260917120000_install_event_channel'), MD5('20260917120000_install_event_channel'), NOW(), '20260917120000_install_event_channel', NOW(), 1),
    (MD5('20260917130000_catalog_item_inputs'), MD5('20260917130000_catalog_item_inputs'), NOW(), '20260917130000_catalog_item_inputs', NOW(), 1),
    (MD5('20260922100000_ai_model_refresh'), MD5('20260922100000_ai_model_refresh'), NOW(), '20260922100000_ai_model_refresh', NOW(), 1),
    (MD5('20260924120000_retire_content_repo'), MD5('20260924120000_retire_content_repo'), NOW(), '20260924120000_retire_content_repo', NOW(), 1),
    (MD5('20260925120000_agent_forks'), MD5('20260925120000_agent_forks'), NOW(), '20260925120000_agent_forks', NOW(), 1),
    (MD5('20260925150000_microsoft_foundry'), MD5('20260925150000_microsoft_foundry'), NOW(), '20260925150000_microsoft_foundry', NOW(), 1),
    (MD5('20260929181728_favorites'), MD5('20260929181728_favorites'), NOW(), '20260929181728_favorites', NOW(), 1),
    (MD5('20261001120000_registry_core'), MD5('20261001120000_registry_core'), NOW(), '20261001120000_registry_core', NOW(), 1),
    (MD5('20261002165818_installation_state'), MD5('20261002165818_installation_state'), NOW(), '20261002165818_installation_state', NOW(), 1),
    (MD5('20261005120000_audit_events'), MD5('20261005120000_audit_events'), NOW(), '20261005120000_audit_events', NOW(), 1),
    (MD5('20261005160000_job_pipeline'), MD5('20261005160000_job_pipeline'), NOW(), '20261005160000_job_pipeline', NOW(), 1),
    (MD5('20261005180000_discovery_scan_requests'), MD5('20261005180000_discovery_scan_requests'), NOW(), '20261005180000_discovery_scan_requests', NOW(), 1),
    (MD5('20261006140000_agent_origin'), MD5('20261006140000_agent_origin'), NOW(), '20261006140000_agent_origin', NOW(), 1),
    (MD5('20261006150000_audit_event_names'), MD5('20261006150000_audit_event_names'), NOW(), '20261006150000_audit_event_names', NOW(), 1),
    (MD5('20261006180000_audit_events_append_only'), MD5('20261006180000_audit_events_append_only'), NOW(), '20261006180000_audit_events_append_only', NOW(), 1),
    (MD5('20261008120000_oidc_sign_in'), MD5('20261008120000_oidc_sign_in'), NOW(), '20261008120000_oidc_sign_in', NOW(), 1),
    (MD5('20261009120000_bmo_demo_identities'), MD5('20261009120000_bmo_demo_identities'), NOW(), '20261009120000_bmo_demo_identities', NOW(), 1),
    (MD5('20261013120000_fork_submissions'), MD5('20261013120000_fork_submissions'), NOW(), '20261013120000_fork_submissions', NOW(), 1),
    (MD5('20261014130000_submission_reopened'), MD5('20261014130000_submission_reopened'), NOW(), '20261014130000_submission_reopened', NOW(), 1),
    (MD5('20261016120000_discovery_repositories'), MD5('20261016120000_discovery_repositories'), NOW(), '20261016120000_discovery_repositories', NOW(), 1),
    (MD5('20261019120000_remove_tenants'), MD5('20261019120000_remove_tenants'), NOW(), '20261019120000_remove_tenants', NOW(), 1),
    (MD5('20261019180000_teams_and_audiences'), MD5('20261019180000_teams_and_audiences'), NOW(), '20261019180000_teams_and_audiences', NOW(), 1),
    (MD5('20261021120000_evidence'), MD5('20261021120000_evidence'), NOW(), '20261021120000_evidence', NOW(), 1),
    (MD5('20261021130000_governance_records'), MD5('20261021130000_governance_records'), NOW(), '20261021130000_governance_records', NOW(), 1),
    (MD5('20261021180000_submission_updates'), MD5('20261021180000_submission_updates'), NOW(), '20261021180000_submission_updates', NOW(), 1),
    (MD5('20261022120000_discovery_matching'), MD5('20261022120000_discovery_matching'), NOW(), '20261022120000_discovery_matching', NOW(), 1),
    (MD5('20261022150000_drop_declared_deployments'), MD5('20261022150000_drop_declared_deployments'), NOW(), '20261022150000_drop_declared_deployments', NOW(), 1),
    (MD5('20261022180000_drop_slugs'), MD5('20261022180000_drop_slugs'), NOW(), '20261022180000_drop_slugs', NOW(), 1),
    (MD5('20261023120000_deployment_requests'), MD5('20261023120000_deployment_requests'), NOW(), '20261023120000_deployment_requests', NOW(), 1),
    (MD5('20261029120000_unpublish_store_yaml'), MD5('20261029120000_unpublish_store_yaml'), NOW(), '20261029120000_unpublish_store_yaml', NOW(), 1),
    (MD5('20261030120000_agent_file_executable'), MD5('20261030120000_agent_file_executable'), NOW(), '20261030120000_agent_file_executable', NOW(), 1),
    (MD5('20261030130000_rename_skills_to_bundles'), MD5('20261030130000_rename_skills_to_bundles'), NOW(), '20261030130000_rename_skills_to_bundles', NOW(), 1),
    (MD5('20261030140000_files_replaced_event'), MD5('20261030140000_files_replaced_event'), NOW(), '20261030140000_files_replaced_event', NOW(), 1),
    (MD5('20261030160000_user_job_roles'), MD5('20261030160000_user_job_roles'), NOW(), '20261030160000_user_job_roles', NOW(), 1),
    (MD5('20261031120000_store_job_roles'), MD5('20261031120000_store_job_roles'), NOW(), '20261031120000_store_job_roles', NOW(), 1),
    (MD5('20261104161906_submission_audience_unset'), MD5('20261104161906_submission_audience_unset'), NOW(), '20261104161906_submission_audience_unset', NOW(), 1),
    (MD5('20261105120000_oidc_editor_return'), MD5('20261105120000_oidc_editor_return'), NOW(), '20261105120000_oidc_editor_return', NOW(), 1),
    (MD5('20261110120000_team_names_ignore_case'), MD5('20261110120000_team_names_ignore_case'), NOW(), '20261110120000_team_names_ignore_case', NOW(), 1),
    (MD5('20261120120000_baseline'), '1a28e48446c4f44d1b93184b004e5c558c1f27dbb47628490ce1bdadd6b5aa42', NOW(), '20261120120000_baseline', NOW(), 1)
ON CONFLICT ("id") DO NOTHING;
