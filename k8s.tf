resource "yandex_iam_service_account" "cluster_sa" {
  name = "cluster-sa"
}

resource "yandex_iam_service_account" "node_sa" {
  name = "nodes-sa"
}

resource "yandex_resourcemanager_folder_iam_member" "cluster-k8s-agent-iam" {
  folder_id = var.folder_id
  role      = "k8s.clusters.agent"
  member    = "serviceAccount:${yandex_iam_service_account.cluster_sa.id}"
}

resource "yandex_resourcemanager_folder_iam_member" "cluster-vpc-admin-iam" {
  folder_id = var.folder_id
  role      = "vpc.publicAdmin"
  member    = "serviceAccount:${yandex_iam_service_account.cluster_sa.id}"
}

resource "yandex_resourcemanager_folder_iam_member" "cluster-logger-writer-iam" {
  folder_id = var.folder_id
  role      = "logging.writer"
  member    = "serviceAccount:${yandex_iam_service_account.cluster_sa.id}"
}

resource "yandex_resourcemanager_folder_iam_member" "node-k8s-puller-iam" {
  folder_id = var.folder_id
  role      = "container-registry.images.puller"
  member    = "serviceAccount:${yandex_iam_service_account.node_sa.id}"
}

resource "yandex_kubernetes_cluster" "ha_cluster" {
  name        = "radar-cluster"
  description = "HA k8s cluster for radar app"
  network_id  = yandex_vpc_network.default.id

  master {
    zonal {
      zone      = yandex_vpc_subnet.main.zone
      subnet_id = yandex_vpc_subnet.main.id
    }

    public_ip = true
    maintenance_policy {
      auto_upgrade = true
      maintenance_window {
        day        = "monday"
        start_time = "15:00"
        duration   = "3h"
      }
      maintenance_window {
        day        = "friday"
        start_time = "10:00"
        duration   = "4h30m"
      }
    }

    master_logging {
      enabled                    = true
      folder_id                  = var.folder_id
      kube_apiserver_enabled     = true
      cluster_autoscaler_enabled = true
      events_enabled             = true
      audit_enabled              = true
    }

    scale_policy {
      auto_scale {
        min_resource_preset_id = "s-c2-m8"
      }
    }
  }

  service_account_id      = yandex_iam_service_account.cluster_sa.id
  node_service_account_id = yandex_iam_service_account.node_sa.id

  release_channel = "STABLE"

  workload_identity_federation {
    enabled = true
  }
}


resource "yandex_kubernetes_node_group" "radar_node_group" {
  cluster_id = yandex_kubernetes_cluster.ha_cluster.id
  name       = "radar-node-group"

  instance_template {
    platform_id = "standard-v3"

    network_interface {
      nat        = false
      subnet_ids = ["${yandex_vpc_subnet.main.id}"]
    }

    resources {
      core_fraction = 20
      memory        = 2
      cores         = 2
    }

    boot_disk {
      type = "network-hdd"
      size = 64
    }

    scheduling_policy {
      preemptible = true
    }

    container_runtime {
      type = "containerd"
    }
  }

  scale_policy {
    fixed_scale {
      size = 1
    }
  }

  allocation_policy {
    location {
      zone = "ru-central1-a"
    }
  }
  maintenance_policy {
    auto_repair  = true
    auto_upgrade = true
    maintenance_window {
      day        = "monday"
      start_time = "15:00"
      duration   = "3h"
    }
    maintenance_window {
      day        = "friday"
      start_time = "10:00"
      duration   = "4h30m"
    }
  }
  workload_identity_federation {
    enabled = true
  }
}
