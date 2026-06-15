variable "folder_id" {
  type    = string
}

provider "yandex" {
  folder_id = var.folder_id
  zone      = "ru-central1-a"
}

