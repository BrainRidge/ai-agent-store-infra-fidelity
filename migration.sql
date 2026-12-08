-- The whole schema in one migration: the 61 migrations from 20260820203531_init
-- to 20261110120000_team_names_ignore_case, squashed on 2026-11-20 before
-- launch. Built from `prisma migrate diff --from-empty`, then corrected to
-- match, object for object, the schema those migrations produced (column order
-- aside), and checked against a pg_dump of a database they built.
--
-- A database migrated before the squash has those 61 in its ledger and not
-- this one. The API refuses to boot on it and names the fix:
-- `npm run db:reset -- <distribution>` locally; on a deployed database whose
-- schema already matches, `prisma migrate resolve --applied` with this
-- migration's name.

CREATE EXTENSION IF NOT EXISTS citext;

-- CreateSchema
CREATE SCHEMA IF NOT EXISTS "public";

-- CreateEnum
CREATE TYPE "surface" AS ENUM ('claude_code', 'rovo', 'microsoft_copilot', 'github_copilot', 'aws_bedrock', 'aws_agentcore', 'microsoft_foundry');

-- CreateEnum
CREATE TYPE "install_scope" AS ENUM ('global', 'workspace');

-- CreateEnum
CREATE TYPE "track" AS ENUM ('business', 'ai_dlc');

-- CreateEnum
CREATE TYPE "phase" AS ENUM ('inception', 'construction', 'operations');

-- CreateEnum
CREATE TYPE "works_with_tool" AS ENUM ('slack', 'microsoft_teams', 'vscode', 'jira', 'github', 'confluence', 'zapier', 'notion');

-- CreateEnum
CREATE TYPE "compliance_tag" AS ENUM ('soc2', 'gdpr', 'enterprise_security');

-- CreateEnum
CREATE TYPE "ai_model" AS ENUM ('gpt_6_astra', 'gpt_5_6_sol', 'claude_opus_5', 'claude_sonnet_5', 'claude_haiku_4_5', 'gemini_3_1_pro', 'gemini_3_8_flash', 'grok_4_7', 'deepseek_v4', 'qwen_3_8_max', 'glm_5_3', 'kimi_k3', 'minimax_m3', 'muse_spark_1_3');

-- CreateEnum
CREATE TYPE "audience" AS ENUM ('everyone', 'teams');

-- CreateEnum
CREATE TYPE "submission_status" AS ENUM ('draft', 'submitted', 'in_review', 'changes_requested', 'published', 'rejected', 'withdrawn');

-- CreateEnum
CREATE TYPE "submission_file_kind" AS ENUM ('item_file', 'icon');

-- CreateEnum
CREATE TYPE "submission_event_type" AS ENUM ('created', 'updated', 'file_added', 'file_removed', 'submitted', 'claimed', 'changes_requested', 'approved', 'published', 'rejected', 'withdrawn', 'reopened', 'files_replaced');

-- CreateEnum
CREATE TYPE "agent_origin" AS ENUM ('user', 'aws_agentcore', 'aws_bedrock', 'azure', 'github');

-- CreateEnum
CREATE TYPE "agent_lifecycle" AS ENUM ('discovered', 'owner_confirmed', 'review_required', 'approved', 'published', 'rejected', 'suspended', 'retired');

-- CreateEnum
CREATE TYPE "deployment_intended_state" AS ENUM ('active', 'suspended', 'retired');

-- CreateEnum
CREATE TYPE "deployment_status" AS ENUM ('requested', 'deploying', 'deployed', 'failed');

-- CreateEnum
CREATE TYPE "deployment_observed_state" AS ENUM ('unknown', 'running', 'stopped', 'missing');

-- CreateEnum
CREATE TYPE "discovery_scan_status" AS ENUM ('running', 'succeeded', 'failed', 'queued');

-- CreateEnum
CREATE TYPE "observation_match_status" AS ENUM ('unmatched', 'proposed', 'confirmed', 'rejected');

-- CreateEnum
CREATE TYPE "approval_status" AS ENUM ('requested', 'approved', 'rejected', 'suspended', 'revoked', 'superseded', 'withdrawn');

-- CreateEnum
CREATE TYPE "approval_decision_source" AS ENUM ('store', 'external');

-- CreateEnum
CREATE TYPE "approval_authority" AS ENUM ('reviewer', 'admin');

-- CreateEnum
CREATE TYPE "source_decision" AS ENUM ('confirmed', 'rejected');

-- CreateEnum
CREATE TYPE "job_role_source" AS ENUM ('store', 'sso');

-- CreateEnum
CREATE TYPE "evidence_scan_status" AS ENUM ('pending', 'clean', 'rejected', 'not_scanned');

-- CreateEnum
CREATE TYPE "evidence_source_kind" AS ENUM ('upload', 'connector');

-- CreateEnum
CREATE TYPE "job_run_status" AS ENUM ('retrying', 'succeeded', 'dead');

-- CreateTable
CREATE TABLE "catalog_items" (
    "id" UUID NOT NULL,
    "agent_id" UUID NOT NULL,
    "display_name" TEXT NOT NULL,
    "subtitle" TEXT,
    "description" TEXT NOT NULL,
    "category" TEXT NOT NULL,
    "track" "track" NOT NULL DEFAULT 'ai_dlc',
    "phase" "phase",
    "tags" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "use_cases" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "capabilities" JSONB NOT NULL DEFAULT '[]',
    "how_it_works" JSONB NOT NULL DEFAULT '[]',
    "surfaces" "surface"[] DEFAULT ARRAY[]::"surface"[],
    "works_with" "works_with_tool"[] DEFAULT ARRAY[]::"works_with_tool"[],
    "recommended_for" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "compliance_security" "compliance_tag"[] DEFAULT ARRAY[]::"compliance_tag"[],
    "recommended_models" "ai_model"[] DEFAULT ARRAY[]::"ai_model"[],
    "department_access" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "role_access" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "bundles" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "version" TEXT NOT NULL,
    "maintainer" TEXT,
    "icon" TEXT,
    "screenshots" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "custom_attributes" JSONB NOT NULL DEFAULT '{}',
    "inputs" JSONB NOT NULL DEFAULT '[]',
    "content_hash" TEXT NOT NULL,
    "active" BOOLEAN NOT NULL DEFAULT true,
    "audience" "audience" NOT NULL DEFAULT 'everyone',
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "catalog_items_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "catalog_item_files" (
    "id" UUID NOT NULL,
    "catalog_item_id" UUID NOT NULL,
    "path" TEXT NOT NULL,
    "size" INTEGER NOT NULL,
    "sha256" TEXT NOT NULL,
    "executable" BOOLEAN NOT NULL DEFAULT false,

    CONSTRAINT "catalog_item_files_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "catalog_item_versions" (
    "id" UUID NOT NULL,
    "catalog_item_id" UUID NOT NULL,
    "submission_id" UUID,
    "release_id" UUID,
    "version" TEXT NOT NULL,
    "content_hash" TEXT NOT NULL,
    "files" JSONB NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "catalog_item_versions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "agents" (
    "id" UUID NOT NULL,
    "number" SERIAL NOT NULL,
    "origin" "agent_origin" NOT NULL DEFAULT 'user',
    "display_id" text GENERATED ALWAYS AS (((
    CASE origin
        WHEN 'user'::public.agent_origin THEN 'U'::text
        WHEN 'aws_agentcore'::public.agent_origin THEN 'AA'::text
        WHEN 'aws_bedrock'::public.agent_origin THEN 'AB'::text
        WHEN 'azure'::public.agent_origin THEN 'MA'::text
        WHEN 'github'::public.agent_origin THEN 'G'::text
        ELSE NULL::text
    END || '-'::text) || lpad((number)::text, GREATEST(3, length((number)::text)), '0'::text))) STORED NOT NULL,
    "name" TEXT NOT NULL,
    "purpose" TEXT NOT NULL DEFAULT '',
    "producing_team" TEXT,
    "accountable_owner_user_id" UUID,
    "lifecycle_status" "agent_lifecycle" NOT NULL DEFAULT 'discovered',
    "classification" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "agents_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "agent_releases" (
    "id" UUID NOT NULL,
    "agent_id" UUID NOT NULL,
    "version" TEXT NOT NULL,
    "source_commit" TEXT,
    "artifact_digest" TEXT,
    "manifest_digest" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "agent_releases_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "agent_lineage" (
    "child_agent_id" UUID NOT NULL,
    "parent_release_id" UUID NOT NULL,
    "reason" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "agent_lineage_pkey" PRIMARY KEY ("child_agent_id")
);

-- CreateTable
CREATE TABLE "deployments" (
    "id" UUID NOT NULL,
    "agent_id" UUID NOT NULL,
    "release_id" UUID,
    "deployment_group" TEXT NOT NULL,
    "account_id" TEXT NOT NULL,
    "region" TEXT,
    "environment" TEXT,
    "config_digest" TEXT,
    "intended_state" "deployment_intended_state" NOT NULL DEFAULT 'active',
    "observed_state" "deployment_observed_state" NOT NULL DEFAULT 'unknown',
    "status" "deployment_status" NOT NULL DEFAULT 'requested',
    "platform" "surface",
    "artifact_digest" TEXT,
    "pipeline_ref" TEXT,
    "failure_reason" TEXT,
    "job_id" UUID,
    "finished_at" TIMESTAMP(3),
    "hosting_team" TEXT NOT NULL,
    "owner_user_id" UUID,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "deployments_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "platform_resources" (
    "id" UUID NOT NULL,
    "platform" "surface" NOT NULL,
    "resource_id" TEXT NOT NULL,
    "account_id" TEXT NOT NULL,
    "region" TEXT,
    "endpoint" TEXT,
    "platform_version" TEXT,
    "first_seen_at" TIMESTAMP(3),
    "last_seen_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "platform_resources_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "deployment_resources" (
    "deployment_id" UUID NOT NULL,
    "platform_resource_id" UUID NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "deployment_resources_pkey" PRIMARY KEY ("deployment_id","platform_resource_id")
);

-- CreateTable
CREATE TABLE "application_consumptions" (
    "id" UUID NOT NULL,
    "application_id" TEXT NOT NULL,
    "deployment_id" UUID NOT NULL,
    "environment" TEXT,
    "budget_owner" TEXT,
    "cost_centre" TEXT,
    "legal_entity" TEXT,
    "effective_from" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "effective_to" TIMESTAMP(3),
    "source" TEXT NOT NULL,
    "recorded_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "application_consumptions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "approvals" (
    "id" UUID NOT NULL,
    "release_id" UUID NOT NULL,
    "use_application_id" TEXT,
    "use_environment" TEXT,
    "use_data_classification" TEXT NOT NULL,
    "use_summary" TEXT NOT NULL,
    "configuration" JSONB NOT NULL DEFAULT '{}',
    "approved_config_digests" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "status" "approval_status" NOT NULL DEFAULT 'requested',
    "risk_tier" TEXT,
    "policy_version" TEXT,
    "conditions" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "expires_at" TIMESTAMP(3),
    "decision_source" "approval_decision_source" NOT NULL,
    "external_system" TEXT,
    "external_ref" TEXT,
    "external_url" TEXT,
    "external_status" TEXT,
    "external_verified_at" TIMESTAMP(3),
    "requested_by_user_id" UUID,
    "requested_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "decided_by_user_id" UUID,
    "decided_at" TIMESTAMP(3),
    "decision_note" TEXT,
    "authority" "approval_authority",
    "authority_body" TEXT,
    "supersedes_approval_id" UUID,
    "status_changed_at" TIMESTAMP(3),
    "status_changed_by_user_id" UUID,
    "status_change_reason" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "approvals_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "approval_evidence" (
    "approval_id" UUID NOT NULL,
    "evidence_id" UUID NOT NULL,
    "release_id" UUID NOT NULL,
    "linked_by_user_id" UUID,
    "linked_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "approval_evidence_pkey" PRIMARY KEY ("approval_id","evidence_id")
);

-- CreateTable
CREATE TABLE "discovery_scans" (
    "id" UUID NOT NULL,
    "platform" "surface" NOT NULL,
    "target" TEXT NOT NULL,
    "region" TEXT,
    "status" "discovery_scan_status" NOT NULL DEFAULT 'queued',
    "error" TEXT,
    "summary" JSONB NOT NULL DEFAULT '{}',
    "requested_by_id" UUID,
    "job_id" UUID,
    "requested_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "started_at" TIMESTAMP(3),
    "finished_at" TIMESTAMP(3),

    CONSTRAINT "discovery_scans_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "discovery_repositories" (
    "id" UUID NOT NULL,
    "url" TEXT NOT NULL,
    "enabled" BOOLEAN NOT NULL DEFAULT true,
    "added_by_id" UUID,
    "added_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "discovery_repositories_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "source_observations" (
    "id" UUID NOT NULL,
    "scan_id" UUID NOT NULL,
    "platform" "surface" NOT NULL,
    "source_ref" TEXT NOT NULL,
    "source_key" TEXT,
    "account_id" TEXT,
    "region" TEXT,
    "data" JSONB NOT NULL DEFAULT '{}',
    "source_time" TIMESTAMP(3),
    "observed_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "platform_resource_id" UUID,
    "match_status" "observation_match_status" NOT NULL DEFAULT 'unmatched',
    "proposed_agent_id" UUID,
    "proposed_release_id" UUID,
    "match_confidence" DOUBLE PRECISION,
    "match_reason" TEXT,
    "match_candidates" JSONB NOT NULL DEFAULT '[]',
    "resolved_by_user_id" UUID,
    "resolved_at" TIMESTAMP(3),

    CONSTRAINT "source_observations_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "discovered_sources" (
    "id" UUID NOT NULL,
    "platform" "surface" NOT NULL,
    "source_key" TEXT NOT NULL,
    "decision" "source_decision" NOT NULL,
    "agent_id" UUID,
    "release_id" UUID,
    "sha256" TEXT,
    "reason" TEXT,
    "observation_id" UUID,
    "decided_by_id" UUID,
    "decided_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "discovered_sources_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "users" (
    "id" UUID NOT NULL,
    "email" TEXT NOT NULL,
    "name" TEXT,
    "is_admin" BOOLEAN NOT NULL DEFAULT false,
    "is_reviewer" BOOLEAN NOT NULL DEFAULT false,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "last_seen_at" TIMESTAMP(3),

    CONSTRAINT "users_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "teams" (
    "id" UUID NOT NULL,
    "name" CITEXT NOT NULL,
    "description" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "teams_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "team_memberships" (
    "team_id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "is_team_admin" BOOLEAN NOT NULL DEFAULT false,
    "added_by_user_id" UUID,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "team_memberships_pkey" PRIMARY KEY ("team_id","user_id")
);

-- CreateTable
CREATE TABLE "store_job_roles" (
    "id" UUID NOT NULL,
    "key" TEXT NOT NULL,
    "role" TEXT NOT NULL,
    "created_by_user_id" UUID,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "store_job_roles_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "user_job_roles" (
    "user_id" UUID NOT NULL,
    "role" TEXT NOT NULL,
    "source" "job_role_source" NOT NULL,
    "assigned_by_user_id" UUID,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "user_job_roles_pkey" PRIMARY KEY ("user_id","source","role")
);

-- CreateTable
CREATE TABLE "user_identities" (
    "id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "issuer" TEXT NOT NULL,
    "subject" TEXT NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "last_sign_in_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "user_identities_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "oidc_auth_requests" (
    "id" UUID NOT NULL,
    "state_hash" TEXT NOT NULL,
    "nonce" TEXT NOT NULL,
    "code_verifier" TEXT NOT NULL,
    "return_to" TEXT,
    "expires_at" TIMESTAMP(3) NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "oidc_auth_requests_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "magic_link_tokens" (
    "id" UUID NOT NULL,
    "token_hash" TEXT NOT NULL,
    "email" TEXT NOT NULL,
    "expires_at" TIMESTAMP(3) NOT NULL,
    "consumed_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "requested_ip" TEXT,

    CONSTRAINT "magic_link_tokens_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "sessions" (
    "id" UUID NOT NULL,
    "token_hash" TEXT NOT NULL,
    "user_id" UUID NOT NULL,
    "expires_at" TIMESTAMP(3) NOT NULL,
    "revoked_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "last_used_at" TIMESTAMP(3),
    "user_agent" TEXT,

    CONSTRAINT "sessions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "catalog_item_teams" (
    "catalog_item_id" UUID NOT NULL,
    "team_id" UUID NOT NULL,

    CONSTRAINT "catalog_item_teams_pkey" PRIMARY KEY ("catalog_item_id","team_id")
);

-- CreateTable
CREATE TABLE "featured_items" (
    "catalog_item_id" UUID NOT NULL,
    "rank" INTEGER NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "featured_items_pkey" PRIMARY KEY ("catalog_item_id")
);

-- CreateTable
CREATE TABLE "install_events" (
    "id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "catalog_item_id" UUID NOT NULL,
    "surface" "surface" NOT NULL,
    "channel" TEXT,
    "scope" "install_scope",
    "version" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "install_events_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "installations" (
    "id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "catalog_item_id" UUID NOT NULL,
    "surface" "surface" NOT NULL,
    "channel" TEXT,
    "scope" "install_scope",
    "location_key" TEXT NOT NULL,
    "client_instance_id" TEXT,
    "workspace_key" TEXT,
    "workspace_label" TEXT,
    "installed_version" TEXT,
    "installed_at" TIMESTAMP(3) NOT NULL,
    "last_seen_at" TIMESTAMP(3) NOT NULL,
    "removed_at" TIMESTAMP(3),

    CONSTRAINT "installations_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "usage_events" (
    "id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "catalog_item_id" UUID NOT NULL,
    "surface" "surface" NOT NULL,
    "session_id" TEXT NOT NULL,
    "use_case" TEXT,
    "started_at" TIMESTAMP(3) NOT NULL,
    "ended_at" TIMESTAMP(3),
    "duration_ms" INTEGER,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "usage_events_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "reviews" (
    "id" UUID NOT NULL,
    "catalog_item_id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "rating" INTEGER NOT NULL,
    "body" TEXT NOT NULL,
    "author_title" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "reviews_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "favorites" (
    "catalog_item_id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "favorites_pkey" PRIMARY KEY ("user_id","catalog_item_id")
);

-- CreateTable
CREATE TABLE "submissions" (
    "id" UUID NOT NULL,
    "submitter_user_id" UUID NOT NULL,
    "target_category" TEXT NOT NULL,
    "audience" "audience",
    "audience_team_ids" UUID[] DEFAULT ARRAY[]::UUID[],
    "status" "submission_status" NOT NULL DEFAULT 'draft',
    "manifest" JSONB NOT NULL DEFAULT '{}',
    "review_notes" TEXT,
    "decided_by_user_id" UUID,
    "decided_at" TIMESTAMP(3),
    "fork_agent_id" UUID,
    "updates_agent_id" UUID,
    "updates_from_version" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "submissions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "submission_files" (
    "id" UUID NOT NULL,
    "submission_id" UUID NOT NULL,
    "kind" "submission_file_kind" NOT NULL DEFAULT 'item_file',
    "path" TEXT NOT NULL,
    "content_hash" TEXT NOT NULL,
    "bytes" INTEGER NOT NULL,
    "content_type" TEXT NOT NULL,
    "executable" BOOLEAN NOT NULL DEFAULT false,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "submission_files_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "submission_events" (
    "id" UUID NOT NULL,
    "submission_id" UUID NOT NULL,
    "actor_user_id" UUID,
    "type" "submission_event_type" NOT NULL,
    "note" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "submission_events_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "evidence" (
    "id" UUID NOT NULL,
    "release_id" UUID NOT NULL,
    "document_id" UUID NOT NULL,
    "version" INTEGER NOT NULL,
    "source_version" TEXT,
    "kind" TEXT NOT NULL,
    "title" TEXT NOT NULL,
    "file_name" TEXT NOT NULL,
    "content_type" TEXT NOT NULL,
    "byte_size" INTEGER NOT NULL,
    "sha256" CHAR(64) NOT NULL,
    "classification" TEXT NOT NULL,
    "storage_key" TEXT NOT NULL,
    "storage_version_id" TEXT NOT NULL,
    "source_kind" "evidence_source_kind" NOT NULL DEFAULT 'upload',
    "source_system" TEXT,
    "source_ref" TEXT,
    "uploaded_by_user_id" UUID,
    "scan_status" "evidence_scan_status" NOT NULL DEFAULT 'pending',
    "retain_until" TIMESTAMP(3) NOT NULL,
    "legal_hold" BOOLEAN NOT NULL DEFAULT false,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "evidence_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "audit_events" (
    "id" UUID NOT NULL,
    "actor_user_id" UUID,
    "actor_email" TEXT,
    "actor_name" TEXT,
    "action" TEXT NOT NULL,
    "entity_type" TEXT NOT NULL,
    "entity_id" UUID NOT NULL,
    "agent_id" UUID,
    "agent_name" TEXT,
    "decision" TEXT,
    "before" JSONB,
    "after" JSONB,
    "request_id" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "audit_events_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "outbox_jobs" (
    "id" UUID NOT NULL,
    "type" TEXT NOT NULL,
    "payload" JSONB NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "sent_at" TIMESTAMP(3),
    "next_attempt_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "send_attempts" INTEGER NOT NULL DEFAULT 0,
    "last_error" TEXT,

    CONSTRAINT "outbox_jobs_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "job_runs" (
    "job_id" UUID NOT NULL,
    "type" TEXT NOT NULL,
    "status" "job_run_status" NOT NULL,
    "attempts" INTEGER NOT NULL DEFAULT 0,
    "last_error" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,
    "finished_at" TIMESTAMP(3),

    CONSTRAINT "job_runs_pkey" PRIMARY KEY ("job_id")
);

-- CreateTable
CREATE TABLE "queue_messages" (
    "id" UUID NOT NULL,
    "body" JSONB NOT NULL,
    "visible_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "receive_count" INTEGER NOT NULL DEFAULT 0,
    "receipt" UUID,
    "dead_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "queue_messages_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "catalog_items_agent_id_key" ON "catalog_items"("agent_id");

-- CreateIndex
CREATE INDEX "catalog_items_active_idx" ON "catalog_items"("active");

-- CreateIndex
CREATE INDEX "catalog_items_category_idx" ON "catalog_items"("category");

-- CreateIndex
CREATE UNIQUE INDEX "catalog_item_files_catalog_item_id_path_key" ON "catalog_item_files"("catalog_item_id", "path");

-- CreateIndex
CREATE UNIQUE INDEX "catalog_item_versions_release_id_key" ON "catalog_item_versions"("release_id");

-- CreateIndex
CREATE INDEX "catalog_item_versions_catalog_item_id_created_at_idx" ON "catalog_item_versions"("catalog_item_id", "created_at");

-- CreateIndex
CREATE UNIQUE INDEX "catalog_item_versions_catalog_item_id_content_hash_key" ON "catalog_item_versions"("catalog_item_id", "content_hash");

-- CreateIndex
CREATE UNIQUE INDEX "agents_number_key" ON "agents"("number");

-- CreateIndex
CREATE UNIQUE INDEX "agents_display_id_key" ON "agents"("display_id");

-- CreateIndex
CREATE INDEX "agents_lifecycle_status_idx" ON "agents"("lifecycle_status");

-- CreateIndex
CREATE UNIQUE INDEX "agent_releases_agent_id_version_key" ON "agent_releases"("agent_id", "version");

-- CreateIndex
CREATE INDEX "agent_lineage_parent_release_id_idx" ON "agent_lineage"("parent_release_id");

-- CreateIndex
CREATE UNIQUE INDEX "deployments_job_id_key" ON "deployments"("job_id");

-- CreateIndex
CREATE INDEX "deployments_agent_id_idx" ON "deployments"("agent_id");

-- CreateIndex
CREATE INDEX "deployments_release_id_idx" ON "deployments"("release_id");

-- CreateIndex
CREATE INDEX "deployments_account_id_idx" ON "deployments"("account_id");

-- CreateIndex
CREATE UNIQUE INDEX "platform_resources_resource_id_key" ON "platform_resources"("resource_id");

-- CreateIndex
CREATE INDEX "platform_resources_account_id_idx" ON "platform_resources"("account_id");

-- CreateIndex
CREATE INDEX "deployment_resources_platform_resource_id_idx" ON "deployment_resources"("platform_resource_id");

-- CreateIndex
CREATE INDEX "application_consumptions_deployment_id_idx" ON "application_consumptions"("deployment_id");

-- CreateIndex
CREATE INDEX "application_consumptions_application_id_idx" ON "application_consumptions"("application_id");

-- CreateIndex
CREATE UNIQUE INDEX "approvals_supersedes_approval_id_key" ON "approvals"("supersedes_approval_id");

-- CreateIndex
CREATE INDEX "approvals_release_id_status_idx" ON "approvals"("release_id", "status");

-- CreateIndex
CREATE INDEX "approvals_use_application_id_idx" ON "approvals"("use_application_id");

-- CreateIndex
CREATE UNIQUE INDEX "approvals_id_release_id_key" ON "approvals"("id", "release_id");

-- CreateIndex
CREATE INDEX "approval_evidence_evidence_id_idx" ON "approval_evidence"("evidence_id");

-- CreateIndex
CREATE UNIQUE INDEX "discovery_scans_job_id_key" ON "discovery_scans"("job_id");

-- CreateIndex
CREATE INDEX "discovery_scans_platform_target_started_at_idx" ON "discovery_scans"("platform", "target", "started_at");

-- CreateIndex
CREATE INDEX "discovery_scans_platform_target_requested_at_idx" ON "discovery_scans"("platform", "target", "requested_at");

-- CreateIndex
CREATE UNIQUE INDEX "discovery_repositories_url_key" ON "discovery_repositories"("url");

-- CreateIndex
CREATE INDEX "source_observations_platform_source_ref_observed_at_idx" ON "source_observations"("platform", "source_ref", "observed_at");

-- CreateIndex
CREATE INDEX "source_observations_platform_source_key_observed_at_idx" ON "source_observations"("platform", "source_key", "observed_at");

-- CreateIndex
CREATE INDEX "source_observations_match_status_idx" ON "source_observations"("match_status");

-- CreateIndex
CREATE UNIQUE INDEX "source_observations_scan_id_source_ref_key" ON "source_observations"("scan_id", "source_ref");

-- CreateIndex
CREATE INDEX "discovered_sources_agent_id_idx" ON "discovered_sources"("agent_id");

-- CreateIndex
CREATE UNIQUE INDEX "discovered_sources_platform_source_key_key" ON "discovered_sources"("platform", "source_key");

-- CreateIndex
CREATE UNIQUE INDEX "users_email_key" ON "users"("email");

-- CreateIndex
CREATE UNIQUE INDEX "teams_name_key" ON "teams"("name");

-- CreateIndex
CREATE INDEX "team_memberships_user_id_idx" ON "team_memberships"("user_id");

-- CreateIndex
CREATE UNIQUE INDEX "store_job_roles_key_key" ON "store_job_roles"("key");

-- CreateIndex
CREATE INDEX "user_identities_user_id_idx" ON "user_identities"("user_id");

-- CreateIndex
CREATE UNIQUE INDEX "user_identities_issuer_subject_key" ON "user_identities"("issuer", "subject");

-- CreateIndex
CREATE UNIQUE INDEX "oidc_auth_requests_state_hash_key" ON "oidc_auth_requests"("state_hash");

-- CreateIndex
CREATE INDEX "oidc_auth_requests_expires_at_idx" ON "oidc_auth_requests"("expires_at");

-- CreateIndex
CREATE UNIQUE INDEX "magic_link_tokens_token_hash_key" ON "magic_link_tokens"("token_hash");

-- CreateIndex
CREATE INDEX "magic_link_tokens_email_created_at_idx" ON "magic_link_tokens"("email", "created_at");

-- CreateIndex
CREATE INDEX "magic_link_tokens_expires_at_idx" ON "magic_link_tokens"("expires_at");

-- CreateIndex
CREATE UNIQUE INDEX "sessions_token_hash_key" ON "sessions"("token_hash");

-- CreateIndex
CREATE INDEX "sessions_user_id_idx" ON "sessions"("user_id");

-- CreateIndex
CREATE INDEX "sessions_expires_at_idx" ON "sessions"("expires_at");

-- CreateIndex
CREATE INDEX "catalog_item_teams_team_id_idx" ON "catalog_item_teams"("team_id");

-- CreateIndex
CREATE INDEX "featured_items_rank_idx" ON "featured_items"("rank");

-- CreateIndex
CREATE INDEX "install_events_catalog_item_id_created_at_idx" ON "install_events"("catalog_item_id", "created_at");

-- CreateIndex
CREATE INDEX "install_events_user_id_created_at_idx" ON "install_events"("user_id", "created_at");

-- CreateIndex
CREATE INDEX "installations_user_id_removed_at_installed_at_idx" ON "installations"("user_id", "removed_at", "installed_at");

-- CreateIndex
CREATE INDEX "installations_user_id_client_instance_id_idx" ON "installations"("user_id", "client_instance_id");

-- CreateIndex
CREATE INDEX "installations_catalog_item_id_idx" ON "installations"("catalog_item_id");

-- CreateIndex
CREATE UNIQUE INDEX "installations_user_id_catalog_item_id_surface_location_key_key" ON "installations"("user_id", "catalog_item_id", "surface", "location_key");

-- CreateIndex
CREATE INDEX "usage_events_catalog_item_id_started_at_idx" ON "usage_events"("catalog_item_id", "started_at");

-- CreateIndex
CREATE UNIQUE INDEX "usage_events_catalog_item_id_session_id_key" ON "usage_events"("catalog_item_id", "session_id");

-- CreateIndex
CREATE INDEX "reviews_catalog_item_id_created_at_idx" ON "reviews"("catalog_item_id", "created_at");

-- CreateIndex
CREATE UNIQUE INDEX "reviews_catalog_item_id_user_id_key" ON "reviews"("catalog_item_id", "user_id");

-- CreateIndex
CREATE INDEX "favorites_catalog_item_id_idx" ON "favorites"("catalog_item_id");

-- CreateIndex
CREATE INDEX "submissions_status_updated_at_idx" ON "submissions"("status", "updated_at");

-- CreateIndex
CREATE INDEX "submissions_submitter_user_id_created_at_idx" ON "submissions"("submitter_user_id", "created_at");

-- CreateIndex
CREATE INDEX "submissions_fork_agent_id_idx" ON "submissions"("fork_agent_id");

-- CreateIndex
CREATE INDEX "submissions_updates_agent_id_idx" ON "submissions"("updates_agent_id");

-- CreateIndex
CREATE UNIQUE INDEX "submission_files_submission_id_path_key" ON "submission_files"("submission_id", "path");

-- CreateIndex
CREATE INDEX "submission_events_submission_id_created_at_idx" ON "submission_events"("submission_id", "created_at");

-- CreateIndex
CREATE INDEX "evidence_release_id_created_at_idx" ON "evidence"("release_id", "created_at");

-- CreateIndex
CREATE INDEX "evidence_sha256_idx" ON "evidence"("sha256");

-- CreateIndex
CREATE UNIQUE INDEX "evidence_document_id_version_key" ON "evidence"("document_id", "version");

-- CreateIndex
CREATE UNIQUE INDEX "evidence_id_release_id_key" ON "evidence"("id", "release_id");

-- CreateIndex
CREATE INDEX "audit_events_entity_type_entity_id_created_at_idx" ON "audit_events"("entity_type", "entity_id", "created_at");

-- CreateIndex
CREATE INDEX "audit_events_agent_id_created_at_idx" ON "audit_events"("agent_id", "created_at");

-- CreateIndex
CREATE INDEX "audit_events_actor_user_id_created_at_idx" ON "audit_events"("actor_user_id", "created_at");

-- CreateIndex
CREATE INDEX "outbox_jobs_sent_at_next_attempt_at_idx" ON "outbox_jobs"("sent_at", "next_attempt_at");

-- CreateIndex
CREATE INDEX "job_runs_status_updated_at_idx" ON "job_runs"("status", "updated_at");

-- CreateIndex
CREATE INDEX "queue_messages_dead_at_visible_at_idx" ON "queue_messages"("dead_at", "visible_at");

-- AddForeignKey
ALTER TABLE "catalog_items" ADD CONSTRAINT "catalog_items_agent_id_fkey" FOREIGN KEY ("agent_id") REFERENCES "agents"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "catalog_item_files" ADD CONSTRAINT "catalog_item_files_catalog_item_id_fkey" FOREIGN KEY ("catalog_item_id") REFERENCES "catalog_items"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "catalog_item_versions" ADD CONSTRAINT "catalog_item_versions_catalog_item_id_fkey" FOREIGN KEY ("catalog_item_id") REFERENCES "catalog_items"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "catalog_item_versions" ADD CONSTRAINT "catalog_item_versions_submission_id_fkey" FOREIGN KEY ("submission_id") REFERENCES "submissions"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "catalog_item_versions" ADD CONSTRAINT "catalog_item_versions_release_id_fkey" FOREIGN KEY ("release_id") REFERENCES "agent_releases"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "agents" ADD CONSTRAINT "agents_accountable_owner_user_id_fkey" FOREIGN KEY ("accountable_owner_user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "agent_releases" ADD CONSTRAINT "agent_releases_agent_id_fkey" FOREIGN KEY ("agent_id") REFERENCES "agents"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "agent_lineage" ADD CONSTRAINT "agent_lineage_child_agent_id_fkey" FOREIGN KEY ("child_agent_id") REFERENCES "agents"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "agent_lineage" ADD CONSTRAINT "agent_lineage_parent_release_id_fkey" FOREIGN KEY ("parent_release_id") REFERENCES "agent_releases"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "deployments" ADD CONSTRAINT "deployments_agent_id_fkey" FOREIGN KEY ("agent_id") REFERENCES "agents"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "deployments" ADD CONSTRAINT "deployments_release_id_fkey" FOREIGN KEY ("release_id") REFERENCES "agent_releases"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "deployments" ADD CONSTRAINT "deployments_owner_user_id_fkey" FOREIGN KEY ("owner_user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "deployment_resources" ADD CONSTRAINT "deployment_resources_deployment_id_fkey" FOREIGN KEY ("deployment_id") REFERENCES "deployments"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "deployment_resources" ADD CONSTRAINT "deployment_resources_platform_resource_id_fkey" FOREIGN KEY ("platform_resource_id") REFERENCES "platform_resources"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "application_consumptions" ADD CONSTRAINT "application_consumptions_deployment_id_fkey" FOREIGN KEY ("deployment_id") REFERENCES "deployments"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "approvals" ADD CONSTRAINT "approvals_release_id_fkey" FOREIGN KEY ("release_id") REFERENCES "agent_releases"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "approvals" ADD CONSTRAINT "approvals_requested_by_user_id_fkey" FOREIGN KEY ("requested_by_user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "approvals" ADD CONSTRAINT "approvals_decided_by_user_id_fkey" FOREIGN KEY ("decided_by_user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "approvals" ADD CONSTRAINT "approvals_supersedes_approval_id_fkey" FOREIGN KEY ("supersedes_approval_id") REFERENCES "approvals"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "approvals" ADD CONSTRAINT "approvals_status_changed_by_user_id_fkey" FOREIGN KEY ("status_changed_by_user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "approval_evidence" ADD CONSTRAINT "approval_evidence_approval_id_release_id_fkey" FOREIGN KEY ("approval_id", "release_id") REFERENCES "approvals"("id", "release_id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "approval_evidence" ADD CONSTRAINT "approval_evidence_evidence_id_release_id_fkey" FOREIGN KEY ("evidence_id", "release_id") REFERENCES "evidence"("id", "release_id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "approval_evidence" ADD CONSTRAINT "approval_evidence_linked_by_user_id_fkey" FOREIGN KEY ("linked_by_user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "discovery_scans" ADD CONSTRAINT "discovery_scans_requested_by_id_fkey" FOREIGN KEY ("requested_by_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "discovery_repositories" ADD CONSTRAINT "discovery_repositories_added_by_id_fkey" FOREIGN KEY ("added_by_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "source_observations" ADD CONSTRAINT "source_observations_scan_id_fkey" FOREIGN KEY ("scan_id") REFERENCES "discovery_scans"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "source_observations" ADD CONSTRAINT "source_observations_platform_resource_id_fkey" FOREIGN KEY ("platform_resource_id") REFERENCES "platform_resources"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "source_observations" ADD CONSTRAINT "source_observations_proposed_agent_id_fkey" FOREIGN KEY ("proposed_agent_id") REFERENCES "agents"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "source_observations" ADD CONSTRAINT "source_observations_proposed_release_id_fkey" FOREIGN KEY ("proposed_release_id") REFERENCES "agent_releases"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "source_observations" ADD CONSTRAINT "source_observations_resolved_by_user_id_fkey" FOREIGN KEY ("resolved_by_user_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "discovered_sources" ADD CONSTRAINT "discovered_sources_agent_id_fkey" FOREIGN KEY ("agent_id") REFERENCES "agents"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "discovered_sources" ADD CONSTRAINT "discovered_sources_release_id_fkey" FOREIGN KEY ("release_id") REFERENCES "agent_releases"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "discovered_sources" ADD CONSTRAINT "discovered_sources_observation_id_fkey" FOREIGN KEY ("observation_id") REFERENCES "source_observations"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "discovered_sources" ADD CONSTRAINT "discovered_sources_decided_by_id_fkey" FOREIGN KEY ("decided_by_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "team_memberships" ADD CONSTRAINT "team_memberships_team_id_fkey" FOREIGN KEY ("team_id") REFERENCES "teams"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "team_memberships" ADD CONSTRAINT "team_memberships_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "user_job_roles" ADD CONSTRAINT "user_job_roles_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "user_identities" ADD CONSTRAINT "user_identities_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "sessions" ADD CONSTRAINT "sessions_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "catalog_item_teams" ADD CONSTRAINT "catalog_item_teams_catalog_item_id_fkey" FOREIGN KEY ("catalog_item_id") REFERENCES "catalog_items"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "catalog_item_teams" ADD CONSTRAINT "catalog_item_teams_team_id_fkey" FOREIGN KEY ("team_id") REFERENCES "teams"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "featured_items" ADD CONSTRAINT "featured_items_catalog_item_id_fkey" FOREIGN KEY ("catalog_item_id") REFERENCES "catalog_items"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "install_events" ADD CONSTRAINT "install_events_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "install_events" ADD CONSTRAINT "install_events_catalog_item_id_fkey" FOREIGN KEY ("catalog_item_id") REFERENCES "catalog_items"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "installations" ADD CONSTRAINT "installations_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "installations" ADD CONSTRAINT "installations_catalog_item_id_fkey" FOREIGN KEY ("catalog_item_id") REFERENCES "catalog_items"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "usage_events" ADD CONSTRAINT "usage_events_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "usage_events" ADD CONSTRAINT "usage_events_catalog_item_id_fkey" FOREIGN KEY ("catalog_item_id") REFERENCES "catalog_items"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "reviews" ADD CONSTRAINT "reviews_catalog_item_id_fkey" FOREIGN KEY ("catalog_item_id") REFERENCES "catalog_items"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "reviews" ADD CONSTRAINT "reviews_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "favorites" ADD CONSTRAINT "favorites_catalog_item_id_fkey" FOREIGN KEY ("catalog_item_id") REFERENCES "catalog_items"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "favorites" ADD CONSTRAINT "favorites_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "submissions" ADD CONSTRAINT "submissions_submitter_user_id_fkey" FOREIGN KEY ("submitter_user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "submissions" ADD CONSTRAINT "submissions_decided_by_user_id_fkey" FOREIGN KEY ("decided_by_user_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "submissions" ADD CONSTRAINT "submissions_fork_agent_id_fkey" FOREIGN KEY ("fork_agent_id") REFERENCES "agents"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "submissions" ADD CONSTRAINT "submissions_updates_agent_id_fkey" FOREIGN KEY ("updates_agent_id") REFERENCES "agents"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "submission_files" ADD CONSTRAINT "submission_files_submission_id_fkey" FOREIGN KEY ("submission_id") REFERENCES "submissions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "submission_events" ADD CONSTRAINT "submission_events_submission_id_fkey" FOREIGN KEY ("submission_id") REFERENCES "submissions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "submission_events" ADD CONSTRAINT "submission_events_actor_user_id_fkey" FOREIGN KEY ("actor_user_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "evidence" ADD CONSTRAINT "evidence_release_id_fkey" FOREIGN KEY ("release_id") REFERENCES "agent_releases"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "evidence" ADD CONSTRAINT "evidence_uploaded_by_user_id_fkey" FOREIGN KEY ("uploaded_by_user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- =============================================================================
-- Below: what schema.prisma cannot express. `prisma migrate diff` does not see
-- these, so a future migration that recreates one of these tables must carry
-- them over by hand. Each names the migration it was first written in; that
-- migration's comments, in Git history, say why it exists.
-- =============================================================================

-- CHECK constraints

-- approvals_decided_has_time (from 20261021130000_governance_records)
ALTER TABLE public.approvals ADD CONSTRAINT approvals_decided_has_time CHECK (((status = ANY (ARRAY['requested'::public.approval_status, 'withdrawn'::public.approval_status])) OR (decided_at IS NOT NULL)));

-- approvals_decision_complete (from 20261021130000_governance_records)
ALTER TABLE public.approvals ADD CONSTRAINT approvals_decision_complete CHECK (((status <> ALL (ARRAY['approved'::public.approval_status, 'suspended'::public.approval_status, 'revoked'::public.approval_status, 'superseded'::public.approval_status])) OR ((risk_tier IS NOT NULL) AND (policy_version IS NOT NULL) AND (expires_at IS NOT NULL) AND (decided_by_user_id IS NOT NULL) AND (decided_at IS NOT NULL) AND (authority IS NOT NULL))));

-- approvals_external_has_reference (from 20261021130000_governance_records)
ALTER TABLE public.approvals ADD CONSTRAINT approvals_external_has_reference CHECK (((decision_source <> 'external'::public.approval_decision_source) OR ((external_system IS NOT NULL) AND (external_ref IS NOT NULL))));

-- approvals_not_superseding_itself (from 20261021130000_governance_records)
ALTER TABLE public.approvals ADD CONSTRAINT approvals_not_superseding_itself CHECK ((supersedes_approval_id IS DISTINCT FROM id));

-- approvals_use_not_blank (from 20261021130000_governance_records)
ALTER TABLE public.approvals ADD CONSTRAINT approvals_use_not_blank CHECK ((((use_application_id IS NULL) OR (use_application_id <> ''::text)) AND ((use_environment IS NULL) OR (use_environment <> ''::text))));

-- discovered_sources_decision_agent (from 20261022120000_discovery_matching)
ALTER TABLE public.discovered_sources ADD CONSTRAINT discovered_sources_decision_agent CHECK (((decision = 'confirmed'::public.source_decision) = (agent_id IS NOT NULL)));

-- evidence_byte_size_positive (from 20261021120000_evidence)
ALTER TABLE public.evidence ADD CONSTRAINT evidence_byte_size_positive CHECK ((byte_size > 0));

-- evidence_sha256_hex (from 20261021120000_evidence)
ALTER TABLE public.evidence ADD CONSTRAINT evidence_sha256_hex CHECK ((sha256 ~ '^[0-9a-f]{64}$'::text));

-- evidence_version_positive (from 20261021120000_evidence)
ALTER TABLE public.evidence ADD CONSTRAINT evidence_version_positive CHECK ((version >= 1));

-- submissions_fork_or_update (from 20261021180000_submission_updates)
ALTER TABLE public.submissions ADD CONSTRAINT submissions_fork_or_update CHECK (((fork_agent_id IS NULL) OR (updates_agent_id IS NULL)));

-- submissions_update_from_version (from 20261021180000_submission_updates)
ALTER TABLE public.submissions ADD CONSTRAINT submissions_update_from_version CHECK (((updates_agent_id IS NULL) = (updates_from_version IS NULL)));


-- Partial and expression indexes

-- approvals_expires_at_approved_idx (from 20261021130000_governance_records)
CREATE INDEX approvals_expires_at_approved_idx ON public.approvals USING btree (expires_at) WHERE (status = 'approved'::public.approval_status);

-- approvals_one_live_per_use (from 20261021130000_governance_records)
CREATE UNIQUE INDEX approvals_one_live_per_use ON public.approvals USING btree (release_id, COALESCE(use_application_id, ''::text), COALESCE(use_environment, ''::text)) WHERE (status = ANY (ARRAY['approved'::public.approval_status, 'suspended'::public.approval_status]));

-- approvals_one_requested_per_use (from 20261021130000_governance_records)
CREATE UNIQUE INDEX approvals_one_requested_per_use ON public.approvals USING btree (release_id, COALESCE(use_application_id, ''::text), COALESCE(use_environment, ''::text)) WHERE (status = 'requested'::public.approval_status);

-- discovery_scans_one_in_flight_per_target (from 20261016120000_discovery_repositories)
CREATE UNIQUE INDEX discovery_scans_one_in_flight_per_target ON public.discovery_scans USING btree (platform, target) WHERE (status = ANY (ARRAY['queued'::public.discovery_scan_status, 'running'::public.discovery_scan_status]));

-- submissions_one_open_per_fork (from 20261013120000_fork_submissions)
CREATE UNIQUE INDEX submissions_one_open_per_fork ON public.submissions USING btree (fork_agent_id) WHERE ((fork_agent_id IS NOT NULL) AND (status = ANY (ARRAY['draft'::public.submission_status, 'submitted'::public.submission_status, 'in_review'::public.submission_status, 'changes_requested'::public.submission_status])));

-- submissions_one_open_update_per_agent (from 20261021180000_submission_updates)
CREATE UNIQUE INDEX submissions_one_open_update_per_agent ON public.submissions USING btree (updates_agent_id) WHERE ((updates_agent_id IS NOT NULL) AND (status = ANY (ARRAY['draft'::public.submission_status, 'submitted'::public.submission_status, 'in_review'::public.submission_status, 'changes_requested'::public.submission_status])));


-- Trigger functions

-- agents_identity_immutable (from 20261006140000_agent_origin)
CREATE FUNCTION public.agents_identity_immutable() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  -- OLD's id rather than NEW's: a generated column is computed after BEFORE
  -- triggers run, so NEW's copy is still null here. The id named is the one
  -- that would have been lost, which is the one worth naming anyway.
  RAISE EXCEPTION
    'agents.origin and agents.number are fixed at creation: % on % refused (origin % -> %, number % -> %)',
    TG_OP, OLD."display_id", OLD."origin", NEW."origin", OLD."number", NEW."number"
    USING ERRCODE = 'integrity_constraint_violation';
END $$;

-- approval_evidence_frozen_once_decided (from 20261021130000_governance_records)
CREATE FUNCTION public.approval_evidence_frozen_once_decided() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
  target_approval_id uuid;
  approval_state approval_status;
  scan evidence_scan_status;
BEGIN
  IF TG_OP = 'UPDATE' THEN
    RAISE EXCEPTION 'evidence links are never edited: unlink and link instead'
      USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  target_approval_id := CASE WHEN TG_OP = 'DELETE' THEN OLD."approval_id" ELSE NEW."approval_id" END;
  SELECT "status" INTO approval_state FROM "approvals" WHERE "id" = target_approval_id FOR SHARE;
  IF approval_state IS DISTINCT FROM 'requested' THEN
    RAISE EXCEPTION 'approval % was decided (%): the evidence it cites is frozen',
      target_approval_id, approval_state
      USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  IF TG_OP = 'INSERT' THEN
    SELECT "scan_status" INTO scan FROM "evidence" WHERE "id" = NEW."evidence_id";
    IF scan NOT IN ('clean', 'not_scanned') THEN
      RAISE EXCEPTION 'evidence % is %: only evidence that passed quarantine can be cited',
        NEW."evidence_id", scan
        USING ERRCODE = 'integrity_constraint_violation';
    END IF;
    RETURN NEW;
  END IF;
  RETURN OLD;
END $$;

-- approvals_frozen_once_decided (from 20261021130000_governance_records)
CREATE FUNCTION public.approvals_frozen_once_decided() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'approvals are never deleted: approval % refused', OLD."id"
      USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  IF NEW."release_id" IS DISTINCT FROM OLD."release_id" THEN
    RAISE EXCEPTION 'an approval''s release never changes: approval % refused', OLD."id"
      USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  IF OLD."status" <> 'requested' AND ROW(
    NEW."use_application_id", NEW."use_environment", NEW."use_data_classification",
    NEW."use_summary", NEW."configuration", NEW."approved_config_digests",
    NEW."risk_tier", NEW."policy_version", NEW."conditions", NEW."expires_at",
    NEW."decision_source", NEW."external_system", NEW."external_ref", NEW."external_url",
    NEW."decided_by_user_id", NEW."decided_at", NEW."decision_note",
    NEW."authority", NEW."authority_body", NEW."supersedes_approval_id"
  ) IS DISTINCT FROM ROW(
    OLD."use_application_id", OLD."use_environment", OLD."use_data_classification",
    OLD."use_summary", OLD."configuration", OLD."approved_config_digests",
    OLD."risk_tier", OLD."policy_version", OLD."conditions", OLD."expires_at",
    OLD."decision_source", OLD."external_system", OLD."external_ref", OLD."external_url",
    OLD."decided_by_user_id", OLD."decided_at", OLD."decision_note",
    OLD."authority", OLD."authority_body", OLD."supersedes_approval_id"
  ) THEN
    RAISE EXCEPTION 'approval % was decided (%) and is frozen: record a new approval that supersedes it',
      OLD."id", OLD."status"
      USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  RETURN NEW;
END $$;

-- audit_events_append_only (from 20261006140000_agent_origin)
CREATE FUNCTION public.audit_events_append_only() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION 'audit_events is append-only: % refused', TG_OP
    USING ERRCODE = 'insufficient_privilege';
END $$;

-- evidence_write_once (from 20261021120000_evidence)
CREATE FUNCTION public.evidence_write_once() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'evidence rows are never deleted'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  IF (NEW."id", NEW."release_id", NEW."document_id", NEW."version", NEW."source_version",
      NEW."kind", NEW."title", NEW."file_name", NEW."content_type", NEW."byte_size",
      NEW."sha256", NEW."classification", NEW."storage_key", NEW."storage_version_id",
      NEW."source_kind", NEW."source_system", NEW."source_ref", NEW."uploaded_by_user_id",
      NEW."created_at")
     IS DISTINCT FROM
     (OLD."id", OLD."release_id", OLD."document_id", OLD."version", OLD."source_version",
      OLD."kind", OLD."title", OLD."file_name", OLD."content_type", OLD."byte_size",
      OLD."sha256", OLD."classification", OLD."storage_key", OLD."storage_version_id",
      OLD."source_kind", OLD."source_system", OLD."source_ref", OLD."uploaded_by_user_id",
      OLD."created_at") THEN
    RAISE EXCEPTION 'evidence is write-once: only scan_status, retain_until and legal_hold may change'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  IF NEW."retain_until" < OLD."retain_until" THEN
    RAISE EXCEPTION 'evidence retain_until may only be extended'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  RETURN NEW;
END $$;


-- Triggers

-- agents_identity_immutable (from 20261006140000_agent_origin)
CREATE TRIGGER agents_identity_immutable BEFORE UPDATE OF origin, number ON public.agents FOR EACH ROW WHEN (((old.origin IS DISTINCT FROM new.origin) OR (old.number IS DISTINCT FROM new.number))) EXECUTE FUNCTION public.agents_identity_immutable();

-- approval_evidence_frozen_once_decided (from 20261021130000_governance_records)
CREATE TRIGGER approval_evidence_frozen_once_decided BEFORE INSERT OR DELETE OR UPDATE ON public.approval_evidence FOR EACH ROW EXECUTE FUNCTION public.approval_evidence_frozen_once_decided();

-- approvals_frozen_once_decided (from 20261021130000_governance_records)
CREATE TRIGGER approvals_frozen_once_decided BEFORE DELETE OR UPDATE ON public.approvals FOR EACH ROW EXECUTE FUNCTION public.approvals_frozen_once_decided();

-- audit_events_append_only (from 20261006140000_agent_origin)
CREATE TRIGGER audit_events_append_only BEFORE DELETE OR UPDATE ON public.audit_events FOR EACH ROW EXECUTE FUNCTION public.audit_events_append_only();

-- evidence_write_once (from 20261021120000_evidence)
CREATE TRIGGER evidence_write_once BEFORE DELETE OR UPDATE ON public.evidence FOR EACH ROW EXECUTE FUNCTION public.evidence_write_once();

-- Prisma migration ledger for this squashed schema.
-- Mark the 61 migrations represented by this file as applied so the API does
-- not try to replay migrations that predate the squashed migration.
CREATE TABLE IF NOT EXISTS public."_prisma_migrations" (
    "id" VARCHAR(36) PRIMARY KEY NOT NULL,
    "checksum" VARCHAR(64) NOT NULL,
    "finished_at" TIMESTAMPTZ,
    "migration_name" VARCHAR(255) NOT NULL,
    "logs" TEXT,
    "rolled_back_at" TIMESTAMPTZ,
    "started_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "applied_steps" INTEGER NOT NULL DEFAULT 0
);

INSERT INTO public."_prisma_migrations"
    ("id", "checksum", "finished_at", "migration_name", "started_at", "applied_steps")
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
    (MD5('20261110120000_team_names_ignore_case'), MD5('20261110120000_team_names_ignore_case'), NOW(), '20261110120000_team_names_ignore_case', NOW(), 1)
ON CONFLICT ("id") DO NOTHING;