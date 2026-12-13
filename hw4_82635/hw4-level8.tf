resource "yandex_vpc_security_group" "web" {
  name       = "hw4-web"
  network_id = yandex_vpc_network.hw4.id

  ingress {
    description    = "HTTP demonstration from the VPS"
    protocol       = "TCP"
    port           = 8080
    v4_cidr_blocks = [var.ssh_source_cidr]
  }

  ingress {
    description       = "NLB health checks"
    protocol          = "TCP"
    port              = 8080
    predefined_target = "loadbalancer_healthchecks"
  }

  ingress {
    description       = "SSH administration from hw4-probe"
    protocol          = "TCP"
    port              = 22
    security_group_id = yandex_vpc_security_group.probe.id
  }
}

resource "yandex_compute_instance" "web" {
  for_each = toset(["hw4-web-1", "hw4-web-2"])

  name        = each.key
  hostname    = each.key
  zone        = yandex_vpc_subnet.web[each.key].zone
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
    subnet_id          = yandex_vpc_subnet.web[each.key].id
    nat                = false
    security_group_ids = [yandex_vpc_security_group.web.id]
  }

  metadata = {
    enable-oslogin = "false"

    user-data = "#cloud-config\n${yamlencode({
      users = [{
        name                = "ubuntu"
        shell               = "/bin/bash"
        lock_passwd         = true
        sudo                = "ALL=(ALL) NOPASSWD:ALL"
        ssh_authorized_keys = [trimspace(file(pathexpand("~/.ssh/hw4-yandex-v2.pub")))]
      }]
      ssh_pwauth = false
      write_files = [
        {
          path    = "/opt/hw4-web/index.html"
          content = "Hello from ${each.key}\n"
        },
        {
          path    = "/opt/hw4-web/health"
          content = "ok\n"
        },
        {
          path    = "/etc/systemd/system/hw4-web.service"
          content = <<-UNIT
            [Unit]
            Description=HW4 HTTP service
            After=network.target

            [Service]
            Type=simple
            User=nobody
            ExecStart=/usr/bin/python3 -m http.server 8080 --bind 0.0.0.0 --directory /opt/hw4-web
            Restart=on-failure

            [Install]
            WantedBy=multi-user.target
          UNIT
        }
      ]
      runcmd = [
        ["systemctl", "daemon-reload"],
        ["systemctl", "enable", "--now", "hw4-web.service"]
      ]
    })}"
  }
}

resource "yandex_lb_target_group" "web" {
  name = "hw4-web-targets"

  dynamic "target" {
    for_each = yandex_compute_instance.web

    content {
      subnet_id = yandex_vpc_subnet.web[target.key].id
      address   = target.value.network_interface[0].ip_address
    }
  }
}

resource "yandex_lb_network_load_balancer" "web" {
  name = "hw4-web-nlb"
  type = "external"

  listener {
    name        = "http"
    protocol    = "tcp"
    port        = 80
    target_port = 8080

    external_address_spec {
      ip_version = "ipv4"
    }
  }

  attached_target_group {
    target_group_id = yandex_lb_target_group.web.id

    healthcheck {
      name = "http-health"

      http_options {
        path = "/health"
        port = 8080
      }
    }
  }
}

output "web_backend_ips" {
  value = { for name, vm in yandex_compute_instance.web : name => vm.network_interface[0].ip_address }
}

output "web_balancer_ip" {
  value = one(one(yandex_lb_network_load_balancer.web.listener).external_address_spec).address
}
