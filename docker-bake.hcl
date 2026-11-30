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

variable "VERSION_QBITTORRENT_5_1" {
  default = ""
}

variable "VERSION_PHP_8_4" {
  default = ""
}

variable "VERSION_PHP_7_4" {
  default = ""
}

variable "VERSION_WORDPRESS_7_1" {
  default = ""
}

variable "VERSION_WORDPRESS_5_2" {
  default = ""
}

variable "VERSION_HEADLESS_CHROME_TRIXIE" {
  default = ""
}

function "image_tags" {
  params = [name, tags]
  result = [for t in tags : "${REGISTRY}/${REPO}/${name}:${t}"]
}

function "info_tag" {
  params = [name, version, suffix]
  result = version != "" ? ["${REGISTRY}/${REPO}/${name}:${version}${suffix}"] : []
}

function "version_label" {
  params = [version]
  result = version != "" ? { "org.opencontainers.image.version" = version } : {}
}

group "default" {
  targets = [
    "qbittorrent-5-1",
    "php-8-4",
    "php-7-4",
    "wordpress-7-1",
    "wordpress-5-2",
    "headless-chrome-trixie",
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
  tags       = concat(image_tags("qbittorrent", ["5.1-trixie", "trixie"]), info_tag("qbittorrent", VERSION_QBITTORRENT_5_1, "-trixie"))
  labels     = version_label(VERSION_QBITTORRENT_5_1)
}

target "php-8-4" {
  inherits   = ["_common"]
  context    = "images/php"
  dockerfile = "Dockerfile.8.4"
  tags       = concat(image_tags("php", ["8.4-apache-trixie", "8.4-trixie", "8.4"]), info_tag("php", VERSION_PHP_8_4, "-apache-trixie"))
  labels     = version_label(VERSION_PHP_8_4)
}

target "php-7-4" {
  inherits   = ["_common"]
  context    = "images/php"
  dockerfile = "Dockerfile.7.4"
  tags       = concat(image_tags("php", ["7.4-apache-trixie", "7.4-trixie", "7.4"]), info_tag("php", VERSION_PHP_7_4, "-apache-trixie"))
  labels     = version_label(VERSION_PHP_7_4)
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
  tags   = concat(image_tags("wordpress", ["7.1-php8.4-trixie"]), info_tag("wordpress", VERSION_WORDPRESS_7_1, "-php8.4-trixie"))
  labels = version_label(VERSION_WORDPRESS_7_1)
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
  tags   = concat(image_tags("wordpress", ["5.2-php7.4-trixie"]), info_tag("wordpress", VERSION_WORDPRESS_5_2, "-php7.4-trixie"))
  labels = version_label(VERSION_WORDPRESS_5_2)
}

target "headless-chrome-trixie" {
  inherits   = ["_common"]
  context    = "images/headless-chrome"
  dockerfile = "Dockerfile"
  tags       = concat(image_tags("headless-chrome", ["trixie"]), info_tag("headless-chrome", VERSION_HEADLESS_CHROME_TRIXIE, "-trixie"))
  labels     = version_label(VERSION_HEADLESS_CHROME_TRIXIE)
}
