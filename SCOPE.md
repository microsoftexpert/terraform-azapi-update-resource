# SCOPE — terraform-azapi-update-resource  (lightweight)

## Design intent
Wrapper around `azapi_update_resource` to **patch a subset of properties on an existing ARM resource**
without owning its lifecycle. On `terraform destroy`, no operation runs and the patched values remain.
Use it to set a property `azurerm` cannot express, or to manage a slice of a resource owned by another
module/team. Plan-only authoring; a human applies from CI.

## In scope
- Keystone: `azapi_update_resource.this` — patches the existing resource identified by `resource_id`
  (ARM `type@api-version` caller-supplied). Manages ONLY the properties present in `body`.

## Out of scope / consumed by id
- The target resource itself (created and owned elsewhere) — consumed by `resource_id`.

## Consumes
| Input | Type | Source module |
|---|---|---|
| resource_id | string (ARM ID) | the module/team that OWNS the target (e.g. `terraform-azapi-resource`, an azurerm resource) |

## 🔑 Required Azure RBAC Permissions
Type-dependent (the target type is caller-supplied). The apply identity needs, on the target resource:
- `Microsoft.<RP>/<resource>/read` and `/write` — to read current state and PATCH it. This module
  performs **no** create or delete.
- RP registration: `Microsoft.<RP>` already registered (the target exists, so normally it is).
- Least-privilege: a custom role limited to read + write on the target type, or the relevant
  service-specific Contributor — scoped to the target resource, not the whole subscription. Route role
  design to Cloud Security / IAM.

## Azure Prerequisites
- The TARGET resource already exists (this module does not create it).
- The chosen `type` api-version is valid for the target in its region (confirm via Microsoft Learn).
- Terraform `>= 1.12`; azapi `~> 2.10`; provider `enable_preflight = true` recommended.
- Auth configured by the caller (OIDC / workload identity preferred); this module configures none.

## Emits
| Output | Description | Consumed by |
|---|---|---|
| id | ARM resource ID of the patched resource | downstream references |
| resource_id | The resolved target ARM ID | auditing / chaining |
| output | Opt-in read-back of `response_export_values` (`{}` by default) | downstream config |

## Provider gotchas
- `destroy` is a **NO-OP**: the patched properties remain on the resource; this module does not revert
  them. Removing the module from config simply stops managing those properties.
- `name`/`parent_id` are mutually exclusive with `resource_id` (even an explicit null counts as "set"),
  so this module targets by `resource_id` only. Compose the ID from pieces with
  `provider::azapi::build_resource_id(parent_id, type, name)`.
- Only properties present in `body` are managed; properties not listed are left untouched.
- `ignore_missing_property = true` keeps un-echoed (e.g. secret) props from showing as drift.
- This primitive has no `tags` / `location` / `identity` / `schema_validation_enabled` / `ignore_null_property`.

## Design decisions
- Targets by `resource_id` only (the unambiguous mode); this avoids the provider's name/resource_id
  mutual-exclusion conflict and keeps the contract simple.
- Secrets via write-only `sensitive_body`; `response_export_values` defaults `[]`.
- `body` typed `any` (generic patch passthrough; the documented exception for a primitive wrapper).
