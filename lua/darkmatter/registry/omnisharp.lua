local assets = {}
for target, name in pairs({
  darwin_x64 = "osx-x64",
  darwin_arm64 = "osx-arm64",
  linux_x64 = "linux-x64",
  linux_arm64 = "linux-arm64",
  win_x64 = "win-x64",
  win_arm64 = "win-arm64",
}) do
  assets[#assets + 1] = { target = target, file = "omnisharp-" .. name .. ".zip:libexec/" }
end

return {
  name = "omnisharp",
  description = "C# language server",
  homepage = "https://github.com/OmniSharp/omnisharp-roslyn",
  licenses = { "MIT" },
  languages = { "C#" },
  categories = { "LSP" },
  source = { id = "pkg:github/OmniSharp/omnisharp-roslyn@v2.0.0", asset = assets },
  bin = { OmniSharp = "dotnet:libexec/OmniSharp.dll" },
  neovim = { lspconfig = "omnisharp" },
}
