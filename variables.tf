# ---------------------------------------------------------------------------------------------------
# tf_mod_azapi_update_resource — variables
#
# Wrapper around `azapi_update_resource`: PATCH a subset of properties on an EXISTING ARM resource
# WITHOUT owning its lifecycle. On `terraform destroy` no operation runs and the patched properties
# stay on the resource. Use it to set properties azurerm cannot express, or to manage a slice of a
# resource another team/module owns.
#
# Schema differs from azapi_resource (confirmed against live v2.10.0): NO tags / location / identity /
# schema_validation_enabled / ignore_null_property. Body is the property subset to patch.
#
# Targeting: this module targets the existing resource by `resource_id` only. The provider treats
# `name`/`parent_id` as MUTUALLY EXCLUSIVE with `resource_id` (and even an explicit null counts as
# "present"), so we expose the single unambiguous mode. To target by name + parent, compose the ID,
# e.g. resource_id = provider::azapi::build_resource_id(parent_id, "Microsoft.X/y", name).
# ---------------------------------------------------------------------------------------------------

variable "type" {
 type = string
 description = <<-EOT
 The ARM resource type and API version of the EXISTING resource being patched, in the form
 `<resource-type>@<api-version>`, e.g. "Microsoft.Storage/storageAccounts@2025-06-01".
 Changing the resource-type portion re-targets (force-new). Pin the api-version deliberately.
 EOT

 validation {
 condition = can(regex("^.+/.+@.+$", var.type))
 error_message = "type must be in the form \"<Namespace>/<resource>@<api-version>\", e.g. \"Microsoft.Storage/storageAccounts@2025-06-01\"."
 }
}

variable "resource_id" {
 type = string
 description = <<-EOT
 Full ARM resource ID of the EXISTING resource to patch, e.g.
 "/subscriptions/<sub>/resourceGroups/<rg>/providers/Microsoft.Storage/storageAccounts/<name>".
 Changing it re-targets (force-new). Build it from pieces with
 provider::azapi::build_resource_id(parent_id, type, name) where convenient.
 EOT

 validation {
 condition = startswith(var.resource_id, "/")
 error_message = "resource_id must be a full ARM resource ID beginning with \"/\" (e.g. \"/subscriptions/.../providers/Microsoft.X/y/<name>\")."
 }
}

variable "body" {
 type = any
 default = {}
 description = <<-EOT
 The SUBSET of properties to patch, as a NATIVE HCL object (never jsonencode). Only the properties
 present here are managed; properties not listed are left untouched. ARM keys are camelCase, e.g.:
 body = { properties = { minimumTlsVersion = "TLS1_2" } }
 Typed `any` because this primitive patches arbitrary types; secrets go in `sensitive_body`.
 EOT
}

variable "sensitive_body" {
 type = any
 default = null
 sensitive = true
 description = "Write-only secret-bearing fragment merge-patched into the request body. NEVER persisted to state. Use for credentials; never place secrets in `body`."
}

variable "sensitive_body_version" {
 type = map(string)
 default = {}
 description = "Map of `sensitive_body` property paths to opaque version strings; bump a value to force that write-only property to be re-sent."
}

variable "behavior" {
 description = <<-EOT
 azapi behavior controls for the patch. Secure defaults; override deliberately.
 NOTE: azapi_update_resource has NO schema_validation_enabled and NO ignore_null_property.
 {
 ignore_casing = optional(bool, false)
 ignore_missing_property = optional(bool, true) # un-echoed (e.g. secret) props won't show as drift
 response_export_values = optional(any, []) # export NOTHING by default
 locks = optional(list(string), [])
 ignore_other_items_in_list = optional(list(string), [])
 list_unique_id_property = optional(map(string), {})
 retry = optional(object({
 error_message_regex = list(string)
 interval_seconds = optional(number, 10) # 1..120
 max_interval_seconds = optional(number, 180) # 1..300
 }))
 }
 EOT
 type = object({
 ignore_casing = optional(bool, false)
 ignore_missing_property = optional(bool, true)
 response_export_values = optional(any, [])
 locks = optional(list(string), [])
 ignore_other_items_in_list = optional(list(string), [])
 list_unique_id_property = optional(map(string), {})
 retry = optional(object({
 error_message_regex = list(string)
 interval_seconds = optional(number, 10)
 max_interval_seconds = optional(number, 180)
 }))
 })
 default = {}

 validation {
 condition = var.behavior.retry == null ? true: (var.behavior.retry.interval_seconds >= 1 && var.behavior.retry.interval_seconds <= 120)
 error_message = "behavior.retry.interval_seconds must be between 1 and 120."
 }
 validation {
 condition = var.behavior.retry == null ? true: (var.behavior.retry.max_interval_seconds >= 1 && var.behavior.retry.max_interval_seconds <= 300)
 error_message = "behavior.retry.max_interval_seconds must be between 1 and 300."
 }
}

variable "timeouts" {
 type = object({
 create = optional(string)
 read = optional(string)
 update = optional(string)
 delete = optional(string)
 })
 default = null
 description = "Optional operation timeouts as Go durations, e.g. { update = \"30m\" }."
}

variable "replace_triggers_external_values" {
 type = any
 default = null
 description = <<-EOT
 When this value changes (and is not null), the update resource is replaced (re-patched). Use to
 re-apply the patch when external values change, e.g. [var.sku]. Set to null to disable.
 EOT
}

variable "request_options" {
 description = <<-EOT
 Advanced: extra HTTP headers / query parameters for the read and update requests. Empty by default.
 (azapi_update_resource performs only read + update — no create/delete of the target.)
 EOT
 type = object({
 read_headers = optional(map(string), {})
 read_query_parameters = optional(map(list(string)), {})
 update_headers = optional(map(string), {})
 update_query_parameters = optional(map(list(string)), {})
 })
 default = {}
}
