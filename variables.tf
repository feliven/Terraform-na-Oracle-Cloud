variable "tenancy_ocid" {
  description = "tenancy ocid where to create the sources"
  type        = string
  default     = "ocid1.tenancy.oc1..aaaaaaaa3pthisbjeeccoy2fgn4rszv6cckptprrwza4voikbuuw4tybksfq"
}

variable "user_ocid" {
  description = "ocid of user that terraform will use to create the resources"
  type        = string
  default     = "ocid1.user.oc1..aaaaaaaa3pf6xd2asd2smvgyqjdd5r73dazraf6izwq62dye7gb475exhhta"
}

variable "compartment_ocid" {
  description = "compartment ocid where to create all resources - root, same as tenancy_ocid"
  type        = string
  default     = "ocid1.tenancy.oc1..aaaaaaaa3pthisbjeeccoy2fgn4rszv6cckptprrwza4voikbuuw4tybksfq"
}

variable "source_ocid" {
  description = "The OCID of an image or a boot volume to use, depending on the value of source_type."
  type        = string
  default     = "ocid1.image.oc1.sa-saopaulo-1.aaaaaaaad4e3gp3pv5ak2civx35e76rmrkplhj7as5ebdpk5bcldxe4bi63a"
}

variable "vcn_ocid" {
  type    = string
  default = "ocid1.vcn.oc1.sa-saopaulo-1.amaaaaaazc36jzyaqrd3sinkd44wkbn46pbyuppuqlkagxydzqdvm2kvkwma"
}

variable "subnet_ocids" {
  description = "The unique identifiers (OCIDs) of the subnets in which the instance primary VNICs are created."
  type        = list(string)
  default     = ["ocid1.subnet.oc1.sa-saopaulo-1.aaaaaaaa3slj4bgzguwlavbqv6n7iqx4st7vrzxdm5qf6ufseyt3l4ntozpq"]
}

variable "env_content" {
  description = "Conteudo completo do arquivo .env da aplicacao Flask."
  type        = string
  sensitive   = true
}

variable "ssl_cert" {
  description = "Certificado SSL da Cloudflare (/etc/ssl/cloudflare/top.pem)."
  type        = string
  sensitive   = true
}

variable "ssl_key" {
  description = "Chave privada SSL da Cloudflare (/etc/ssl/cloudflare/top.key)."
  type        = string
  sensitive   = true
}

