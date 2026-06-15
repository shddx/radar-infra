resource "yandex_vpc_network" "default" {
  name        = "radar_network"
  description = "Network of the radar infra"
}

resource "yandex_vpc_subnet" "main" {
  zone           = "ru-central1-a"
  v4_cidr_blocks = ["10.10.1.0/24"]
  network_id     = yandex_vpc_network.default.id
  route_table_id = yandex_vpc_route_table.rt.id
}

resource "yandex_vpc_gateway" "nat_gateway" {
  name = "radar-gateway"
  shared_egress_gateway {}
}

resource "yandex_vpc_route_table" "rt" {
  name       = "radar-route-table"
  network_id = yandex_vpc_network.default.id

  static_route {
    destination_prefix = "0.0.0.0/0"
    gateway_id         = yandex_vpc_gateway.nat_gateway.id
  }
}
