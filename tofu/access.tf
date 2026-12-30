resource "cloudflare_zero_trust_access_policy" "owner" {
  account_id       = var.account_id
  name             = "Só o dono"
  decision         = "allow"
  include          = [{ email = { email = var.owner_email } }]
  session_duration = "24h"
}

resource "cloudflare_zero_trust_access_policy" "public" {
  account_id = var.account_id
  name       = "Público"
  decision   = "bypass"
  include    = [{ everyone = {} }]
}

resource "cloudflare_zero_trust_access_application" "panel" {
  for_each = local.panels

  account_id       = var.account_id
  name             = each.key
  type             = "self_hosted"
  domain           = "${each.key}.${var.zone_name}"
  destinations     = [{ type = "public", uri = "${each.key}.${var.zone_name}" }]
  session_duration = "24h"
  policies         = [{ id = cloudflare_zero_trust_access_policy.owner.id, precedence = 1 }]
}

# O caminho mais específico vence: /webhook fica público mesmo com o app atrás do Access.
resource "cloudflare_zero_trust_access_application" "public_path" {
  for_each = local.public_paths

  account_id   = var.account_id
  name         = "${each.value.app} /${each.value.path} (público)"
  type         = "self_hosted"
  domain       = "${each.value.app}.${var.zone_name}/${each.value.path}"
  destinations = [{ type = "public", uri = "${each.value.app}.${var.zone_name}/${each.value.path}" }]
  policies     = [{ id = cloudflare_zero_trust_access_policy.public.id, precedence = 1 }]
}
