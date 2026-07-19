# ---------------------------------------------------------------------------------------------------
# tf_mod_azapi_update_resource — main
#
# A thin, total renderer over the `azapi_update_resource` primitive. Patches a property subset of an
# existing ARM resource; does not own its lifecycle (destroy is a no-op). Secrets via sensitive_body.
# ---------------------------------------------------------------------------------------------------

resource "azapi_update_resource" "this" {
 type = var.type

 # Target the existing resource by full ARM ID. (name/parent_id are deliberately NOT set — the
 # provider treats them as mutually exclusive with resource_id even when null.)
 resource_id = var.resource_id

 # The property subset to patch (native HCL). NEVER jsonencode.
 body = var.body

 # Secrets are write-only: merge-patched into the request body, never persisted to state.
 sensitive_body = var.sensitive_body
 sensitive_body_version = var.sensitive_body_version

 # Secure-by-default behavior controls (no schema_validation_enabled / ignore_null_property on this primitive).
 ignore_casing = var.behavior.ignore_casing
 ignore_missing_property = var.behavior.ignore_missing_property
 response_export_values = var.behavior.response_export_values
 locks = var.behavior.locks
 ignore_other_items_in_list = var.behavior.ignore_other_items_in_list
 list_unique_id_property = var.behavior.list_unique_id_property

 replace_triggers_external_values = var.replace_triggers_external_values

 read_headers = var.request_options.read_headers
 read_query_parameters = var.request_options.read_query_parameters
 update_headers = var.request_options.update_headers
 update_query_parameters = var.request_options.update_query_parameters

 # retry is a single nested-object attribute; deprecated multiplier / randomization_factor omitted.
 retry = var.behavior.retry == null ? null: {
 error_message_regex = var.behavior.retry.error_message_regex
 interval_seconds = var.behavior.retry.interval_seconds
 max_interval_seconds = var.behavior.retry.max_interval_seconds
 }

 dynamic "timeouts" {
 for_each = var.timeouts == null ? []: [var.timeouts]
 content {
 create = timeouts.value.create
 read = timeouts.value.read
 update = timeouts.value.update
 delete = timeouts.value.delete
 }
 }
}
