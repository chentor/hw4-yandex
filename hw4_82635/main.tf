terraform {
  required_providers {
    yandex = {
      source = "yandex-cloud/yandex"
    }
  }
}

provider "yandex" {
  zone = "ru-central1-a"
}

variable "ssh_source_cidr" {
  type = string
}

resource "yandex_vpc_network" "hw4" {
  name = "hw4-network"
}

resource "yandex_vpc_subnet" "hw4" {
  name           = "hw4-subnet"
  zone           = "ru-central1-a"
  network_id     = yandex_vpc_network.hw4.id
  v4_cidr_blocks = ["10.42.0.0/24"]
}

resource "yandex_vpc_security_group" "probe" {
  name       = "hw4-probe"
  network_id = yandex_vpc_network.hw4.id

  ingress {
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = [var.ssh_source_cidr]
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_compute_instance" "probe" {
  name        = "hw4-probe"
  hostname    = "hw4-probe"
  platform_id = "standard-v3"

  resources {
    cores         = 2
    core_fraction = 20
    memory        = 2
  }

  boot_disk {
    auto_delete = true

    initialize_params {
      image_id = "fd8n24anq74mi1p5ln3h"
      type     = "network-hdd"
      size     = 20
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.hw4.id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.probe.id]
  }

  metadata = {
    enable-oslogin = "false"
    ssh-keys       = "ubuntu:${trimspace(file(pathexpand("~/.ssh/hw4-yandex-v2.pub")))}"
  }
}

output "subnet_cidr" {
  value = one(yandex_vpc_subnet.hw4.v4_cidr_blocks)
}

output "internal_ip" {
  value = yandex_compute_instance.probe.network_interface[0].ip_address
}

output "public_ip" {
  value = yandex_compute_instance.probe.network_interface[0].nat_ip_address
}
