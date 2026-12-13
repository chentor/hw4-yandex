resource "yandex_vpc_subnet" "web" {
  for_each = {
    hw4-web-1 = { zone = "ru-central1-d", cidr = "10.42.1.0/24" }
    hw4-web-2 = { zone = "ru-central1-e", cidr = "10.42.2.0/24" }
  }

  name           = "${each.key}-subnet"
  zone           = each.value.zone
  network_id     = yandex_vpc_network.hw4.id
  v4_cidr_blocks = [each.value.cidr]
}
