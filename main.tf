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
    "user_data"           = filebase64("startup.sh")
  }
}
