resource "keycloak_role" "cosmotech_modelingapi_admin" {
  realm_id = keycloak_realm.realm.id
  name     = "CosmoTech.ModelingAPI.Admin"
}
