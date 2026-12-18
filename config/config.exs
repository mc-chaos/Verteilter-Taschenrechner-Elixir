import Config

# Compile-time configuration of the umbrella. Environment-specific values
# are read at runtime in runtime.exs, because they come from the environment
# of the container and must not be baked into a release.
#
# There are no per-environment files (config/dev.exs, config/prod.exs, ...)
# in this umbrella yet. If one is added, import it here:
#
#   if File.exists?("config/#{config_env()}.exs") do
#     import_config "#{config_env()}.exs"
#   end
#
# Do not put secrets in this file: it is evaluated at compile time and its
# values end up in the release.
