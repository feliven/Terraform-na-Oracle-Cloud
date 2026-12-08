terraform {
  required_providers {
    oci = {
      source = "oracle/oci"
    }
  }
}

provider "oci" {
  region              = "sa-saopaulo-1"
  auth                = "SecurityToken"
  config_file_profile = "DEFAULT"
}

resource "oci_core_vcn" "vcn" {
  dns_label      = "vcn05091415"
  cidr_block     = "10.0.0.0/16"
  compartment_id = var.compartment_ocid
}

resource "oci_core_subnet" "subnet" {
  vcn_id         = oci_core_vcn.vcn.id
  cidr_block     = "10.0.0.0/24"
  compartment_id = var.compartment_ocid
  dns_label      = "subnet05091415"
}

resource "oci_core_instance" "instance" {
  compartment_id      = var.compartment_ocid
  availability_domain = "jada:SA-SAOPAULO-1-AD-1"
  shape               = "VM.Standard.E2.1.Micro"

  source_details {
    source_id   = var.source_ocid
    source_type = "image"
  }

  create_vnic_details {
    assign_public_ip = "true"
    subnet_id        = oci_core_subnet.subnet.id
  }

  metadata = {
    "ssh_authorized_keys" = file("oci.pub")
    "user_data" = base64encode(templatefile("${path.module}/startup.sh", {
      env_file_b64 = base64encode(var.env_content)
      ssl_cert_b64 = base64encode(var.ssl_cert)
      ssl_key_b64  = base64encode(var.ssl_key)
    }))
  }
}

output "public_ip" {
  value = oci_core_instance.instance.public_ip
}
