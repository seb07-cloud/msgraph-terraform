variable "exempted_app_ids" {
  description = "Object for App Registratons that should be exempted from credential restrictions"
  type        = list(string)
  ## Use Object IDs of the App Registrations
  default = [
    "22e9c739-3a9b-4e0e-9efb-a0cd1550abb1" # spn-msgraph-terraform
  ]
}
