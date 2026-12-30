resource "cloudflare_r2_bucket" "backup" {
  account_id = var.account_id
  name       = "lab-backup"
}
