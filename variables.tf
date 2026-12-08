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
  description = "Conteudo KEY=VALUE com DB_HOST, DB_NAME, DB_USER, DB_PASSWORD e REQUESTY_KEY; restrinja acesso ao tfvars e ao state."
  type        = string
  sensitive   = true

  validation {
    condition = alltrue([
      for key in ["DB_HOST", "DB_NAME", "DB_USER", "DB_PASSWORD", "REQUESTY_KEY"] :
      can(regex("(?m)^${key}=.+$", var.env_content))
    ]) && !can(regex("(?m)^(DB_PASSWORD|REQUESTY_KEY)=CHANGE_ME.*$", var.env_content))
    error_message = "env_content deve conter DB_HOST, DB_NAME, DB_USER, DB_PASSWORD e REQUESTY_KEY; substitua os valores CHANGE_ME por valores novos."
  }
}

variable "ssl_cert" {
  description = "Conteudo do certificado SSL armazenado no tfvars."
  type        = string
  sensitive   = true
}

variable "ssl_key" {
  description = "Conteudo da chave privada SSL; restrinja acesso ao tfvars e ao state."
  type        = string
  sensitive   = true
}

variable "ssh_private_key_path" {
  description = "Caminho local para a chave privada SSH usada pelos provisioners."
  type        = string
  default     = "/Users/feliven/Documents/oci.key"
}

