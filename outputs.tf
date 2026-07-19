# ---------------------------------------------------------------------------------------------------
# tf_mod_azapi_update_resource — outputs
# Primary output `id` first. Never emit a secret. `output` carries only opt-in response_export_values.
# ---------------------------------------------------------------------------------------------------

output "id" {
 description = "The ARM resource ID of the patched resource. Primary cross-resource reference."
 value = azapi_update_resource.this.id
}

output "resource_id" {
 description = "The resolved ARM ID of the target resource (as supplied, or built from name + parent_id)."
 value = azapi_update_resource.this.resource_id
}

output "output" {
 description = <<-EOT
 Read-back properties selected via behavior.response_export_values (an empty object {} by default).
 WARNING: exporting a path that holds secret/PII material will surface it here and in state; keep
 response_export_values = [] and export only non-secret paths.
 EOT
 value = azapi_update_resource.this.output
}
