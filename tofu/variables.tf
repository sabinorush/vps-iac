variable "state_passphrase" {
  description = "Senha que criptografa o state e os planos (16 caracteres ou mais)."
  type        = string
  sensitive   = true
}

variable "account_id" {
  description = "ID da conta na Cloudflare."
  type        = string
}

variable "zone_name" {
  description = "Domínio gerenciado."
  type        = string
}

variable "vps_ip" {
  description = "IPv4 do host. Trocar de fornecedor é mudar este valor e o inventory do Ansible."
  type        = string
}

variable "owner_email" {
  description = "Email que entra nos Painéis pelo Cloudflare Access."
  type        = string
}
