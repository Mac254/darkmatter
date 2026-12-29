local release = "https://download.eclipse.org/jdtls/milestones/1.64.0/jdt-language-server-1.64.0-202612071418.tar.gz"

local function download(target, config)
  return {
    target = target,
    files = {
      ["jdtls.tar.gz"] = release,
      ["lombok.jar"] = "https://projectlombok.org/downloads/lombok.jar",
    },
    config = config,
  }
end

return {
  name = "jdtls",
  description = "Java language server",
  homepage = "https://github.com/eclipse-jdtls/eclipse.jdt.ls",
  licenses = { "EPL-2.0" },
  languages = { "Java" },
  categories = { "LSP" },
  source = {
    id = "pkg:generic/eclipse/eclipse.jdt.ls@v1.64.0",
    download = {
      download({ "darwin_x64", "darwin_arm64" }, "config_mac/"),
      download("linux", "config_linux/"),
      download("win", "config_win/"),
    },
  },
  bin = { jdtls = "python:bin/jdtls" },
  share = {
    ["jdtls/lombok.jar"] = "lombok.jar",
    ["jdtls/plugins/"] = "plugins/",
    ["jdtls/config/"] = "{{source.download.config}}",
  },
  neovim = { lspconfig = "jdtls" },
}
