task "garbd" {
  driver         = "docker"
  kill_timeout   = "30s"
  shutdown_delay = "10s"

  config {
    image        = "ghcr.io/lukasmojzis/galera-arbitrator:8.4"
    network_mode = "host"
    hostname     = "garbd-${meta.site}"
  }

  env {
    GARBD_GROUP   = "grenames-pxc"
    GARBD_ADDRESS = "gcomm://pxc.service.consul:4567"
    GARBD_NAME    = "garbd-${meta.site}"
    GARBD_LOG     = "/dev/stdout"
  }

  service {
    provider = "consul"
    name     = "pxc-garbd"

    tags = [
      "mysql",
      "pxc",
      "garbd",
      "role:arbiter",
      "site:${meta.site}"
    ]
  }

  resources {
    cpu    = 100
    memory = 128
  }
}
