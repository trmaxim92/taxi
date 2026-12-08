# Compile app/assets/stylesheets/*.scss into app/assets/builds.
# Run `bin/rails dartsass:build` after editing SCSS (Docker build does this automatically).
Rails.application.config.dartsass.builds = {
  "admin.scss" => "admin.css"
}
