terraform {
  required_providers {
    azapi = {
      source = "Azure/azapi"
    }
  }
}

locals {
  matching_foundry_accounts = [
    for r in data.azapi_resource_list.cognitive_accounts.output.value :
    r if r.name == var.cosmotech_asset_agentic_app_foundry_name
  ]
}


data "azapi_resource_list" "cognitive_accounts" {

  type                   = "Microsoft.CognitiveServices/accounts@2024-10-01"
  parent_id              = "/subscriptions/${var.cosmotech_asset_agentic_app_foundry_subscription_id}"
  response_export_values = ["value"]

  lifecycle {
    postcondition {
      condition = length([
        for r in self.output.value :
        r if r.name == var.cosmotech_asset_agentic_app_foundry_name
      ]) == 1
      error_message = "Resource '${var.cosmotech_asset_agentic_app_foundry_name}' not found in subscription '${var.cosmotech_asset_agentic_app_foundry_subscription_id}'."
    }
  }
}


data "azapi_resource_action" "foundry_keys" {
  type                   = "Microsoft.CognitiveServices/accounts@2024-10-01"
  resource_id            = local.matching_foundry_accounts[0].id
  action                 = "listKeys"
  method                 = "POST"
  response_export_values = ["key1"]
}
