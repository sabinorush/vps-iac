# Os registros do site (raiz e www) são do Worker da Cloudflare e não passam por aqui.
resource "cloudflare_dns_record" "app" {
  for_each = local.apps

  zone_id = data.cloudflare_zone.main.id
  name    = "${each.key}.${var.zone_name}"
  type    = "A"
  content = var.vps_ip
  ttl     = 1
  proxied = true
}
