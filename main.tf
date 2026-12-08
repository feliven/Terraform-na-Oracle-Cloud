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

  # Envia apenas o script de inicializacao em user_data; os segredos vao por SSH.
  metadata = {
    "ssh_authorized_keys" = file("oci.pub")
    "user_data"           = base64encode(file("${path.module}/startup.sh"))
  }

  # Usada pelos provisioners para acessar a VM e transferir os arquivos.
  connection {
    type        = "ssh"
    user        = "ubuntu"
    host        = self.public_ip
    private_key = file(var.ssh_private_key_path)
    timeout     = "15m"
  }

  # Prepara um diretorio privado para receber temporariamente os arquivos.
  provisioner "remote-exec" {
    inline = [
      "mkdir -p /home/ubuntu/.startup-secrets",
      "chmod 700 /home/ubuntu/.startup-secrets"
    ]
  }

  provisioner "file" {
    content     = var.env_content
    destination = "/home/ubuntu/.startup-secrets/springbootapp.env.upload"
  }

  provisioner "file" {
    content     = var.ssl_cert
    destination = "/home/ubuntu/.startup-secrets/top.pem.upload"
  }

  provisioner "file" {
    content     = var.ssl_key
    destination = "/home/ubuntu/.startup-secrets/top.key.upload"
  }

  # Avisa startup.sh que todos os arquivos foram transferidos e podem ser instalados.
  provisioner "remote-exec" {
    inline = ["touch /home/ubuntu/.startup-secrets/.ready"]
  }
}

output "public_ip" {
  value = oci_core_instance.instance.public_ip
}
