locals {
  apps = yamldecode(file("${path.module}/../apps.yml")).apps

  panels = { for name, app in local.apps : name => app if app.panel }

  public_paths = merge([
    for name, app in local.apps : {
      for path in app.public_paths : "${name}/${path}" => { app = name, path = path }
    }
  ]...)
}
