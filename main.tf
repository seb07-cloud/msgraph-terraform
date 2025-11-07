terraform {
  required_providers {
    msgraph = {
      source = "Microsoft/msgraph"
    }
  }
}

provider "msgraph" {
  use_msi = false
}

##### MT.1002 - Enforce credential policies for applications and service principals #####
resource "msgraph_resource_action" "enforce_complete_credential_policy" {
  resource_url = "policies/defaultAppManagementPolicy"
  method       = "PATCH"

  body = {
    isEnabled = true

    # Application restrictions
    applicationRestrictions = {
      passwordCredentials = [
        {
          restrictionType                     = "passwordAddition"
          maxLifetime                         = null
          restrictForAppsCreatedAfterDateTime = "2021-01-01T10:37:00Z"
        },
        {
          restrictionType                     = "passwordLifetime"
          maxLifetime                         = "P365D"
          restrictForAppsCreatedAfterDateTime = "2017-01-01T10:37:00Z"
        },
        {
          restrictionType                     = "customPasswordAddition"
          maxLifetime                         = null
          restrictForAppsCreatedAfterDateTime = "2015-01-01T10:37:00Z"
        },
        {
          restrictionType                     = "symmetricKeyAddition"
          maxLifetime                         = null
          restrictForAppsCreatedAfterDateTime = "2021-01-01T10:37:00Z"
        },
        {
          restrictionType                     = "symmetricKeyLifetime"
          maxLifetime                         = "P365D"
          restrictForAppsCreatedAfterDateTime = "2015-01-01T10:37:00Z"
        }
      ]
      keyCredentials = [
        {
          restrictionType                     = "asymmetricKeyLifetime"
          maxLifetime                         = "P365D"
          restrictForAppsCreatedAfterDateTime = "2015-01-01T10:37:00Z"
        }
      ]
    }
  }
}

# Create a custom policy without restrictions for exempted apps
resource "msgraph_resource_action" "exemption_policy" {
  resource_url = "policies/appManagementPolicies"
  method       = "POST"

  body = {
    displayName = "Apps Exemption Policy v1.0"
    description = "Relaxed restrictions for legacy applications"
    isEnabled   = true
    restrictions = {
      passwordCredentials = [
        {
          restrictionType                     = "passwordLifetime"
          state                               = "enabled"
          maxLifetime                         = "P365D" # 1 years
          restrictForAppsCreatedAfterDateTime = "2000-01-01T00:00:00Z"
        }
      ]
      keyCredentials = []
    }
  }
}

resource "time_sleep" "wait_10_seconds" {
  depends_on      = [msgraph_resource_action.exemption_policy]
  create_duration = "10s"
}

data "msgraph_resource" "exemption_policies" {
  url = "policies/appManagementPolicies"

  response_export_values = {
    all = "@"
  }

  depends_on = [msgraph_resource_action.exemption_policy]
}

locals {
  exemption_policies = [
    for policy in data.msgraph_resource.exemption_policies.output.all.value :
    policy if policy.displayName == "Apps Exemption Policy v1.0"
  ]
}

resource "msgraph_resource_action" "assign_exemption_to_apps" {
  for_each = toset(var.exempted_app_ids)

  resource_url = "applications/${each.value}/appManagementPolicies/$ref"
  method       = "POST"

  body = {
    "@odata.id" = "https://graph.microsoft.com/beta/policies/appManagementPolicies/${local.exemption_policies[0].id}"
  }

  depends_on = [data.msgraph_resource.exemption_policies]
}

output "policy_ids" {
  value = [for policy in local.exemption_policies : policy.id]
}

output "all_matching_policies" {
  value = local.exemption_policies
}
