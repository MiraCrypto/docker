variable "REGISTRY" {
  default = "ghcr.io"
}

variable "REPO" {
  default = "local/docker"
}

variable "PLATFORMS" {
  default = ["linux/amd64", "linux/arm64"]
}

variable "GIT_URL" {
  default = ""
}

variable "GIT_SHA" {
  default = ""
}

variable "BUILD_DATE" {
  default = ""
}

function "image_tags" {
  params = [name, tags]
  result = [for t in tags : "${REGISTRY}/${REPO}/${name}:${t}"]
}

group "default" {
  targets = [
    "qbittorrent-5-1",
    "php-8-4",
    "php-7-4",
    "wordpress-7-1",
    "wordpress-5-2",
  ]
}

target "_common" {
  platforms = PLATFORMS
  labels = {
    "org.opencontainers.image.source"   = GIT_URL
    "org.opencontainers.image.revision" = GIT_SHA
    "org.opencontainers.image.created"  = BUILD_DATE
  }
}

target "qbittorrent-5-1" {
  inherits   = ["_common"]
  context    = "images/qbittorrent"
  dockerfile = "Dockerfile"
  tags       = image_tags("qbittorrent", ["5.1-trixie", "trixie"])
}

target "php-8-4" {
  inherits   = ["_common"]
  context    = "images/php"
  dockerfile = "Dockerfile.8.4"
  tags       = image_tags("php", ["8.4-apache-trixie", "8.4-trixie", "8.4"])
}

target "php-7-4" {
  inherits   = ["_common"]
  context    = "images/php"
  dockerfile = "Dockerfile.7.4"
  tags       = image_tags("php", ["7.4-apache-trixie", "7.4-trixie", "7.4"])
}

target "wordpress-7-1" {
  inherits   = ["_common"]
  context    = "images/wordpress"
  dockerfile = "Dockerfile"
  contexts = {
    php-base = "target:php-8-4"
  }
  args = {
    WP_BRANCH = "7.1"
  }
  tags = image_tags("wordpress", ["7.1-php8.4-trixie"])
}

target "wordpress-5-2" {
  inherits   = ["_common"]
  context    = "images/wordpress"
  dockerfile = "Dockerfile"
  contexts = {
    php-base = "target:php-7-4"
  }
  args = {
    WP_BRANCH = "5.2"
  }
  tags = image_tags("wordpress", ["5.2-php7.4-trixie"])
}
