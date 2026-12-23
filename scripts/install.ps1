# 用 Windows 自带的 PowerShell 和 curl 安装 Sublime 环境，不依赖 Python 和 Git。
param(
    [switch]$Force,
    [switch]$NoRestart
)

$ErrorActionPreference = "Stop"
$SkillDir = Split-Path -Parent $PSScriptRoot
$FilesDir = Join-Path $SkillDir "files"
$UserSrc = Join-Path $FilesDir "User"
$PackagesJson = Join-Path $FilesDir "packages.json"
$ProxyPrefix = "https://ghproxy.net/"
$TempDir = $env:TEMP

function Write-Log([string]$Message) {
    Write-Host $Message
}

function Stop-Install([string]$Message) {
    Write-Host $Message
    exit 1
}

function Get-SublimePaths {
    $exeCandidates = @(
        "C:\Program Files\Sublime Text\sublime_text.exe",
        (Join-Path $env:LOCALAPPDATA "Programs\Sublime Text\sublime_text.exe")
    )
    $exe = $exeCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $exe) {
        Stop-Install "未找到 Sublime Text，请先安装 Sublime Text 4"
    }
    return @{
        Exe = $exe
        Data = (Join-Path $env:APPDATA "Sublime Text")
    }
}

function Save-Url([string]$Url, [string]$Dest, [switch]$Insecure, [int]$Timeout = 60) {
    $destDir = Split-Path -Parent $Dest
    if ($destDir) {
        New-Item -ItemType Directory -Force -Path $destDir | Out-Null
    }
    $args = @(
        "-4", "-L", "--fail",
        "--connect-timeout", "15",
        "--max-time", "$Timeout",
        "-o", $Dest,
        $Url
    )
    if ($Insecure) {
        $args = @("-k") + $args
    }
    & curl.exe @args | Out-Null
    if (($LASTEXITCODE -eq 0) -and (Test-Path $Dest) -and ((Get-Item $Dest).Length -gt 100)) {
        Write-Log ("下载成功 {0} ({1} bytes)" -f (Split-Path $Dest -Leaf), (Get-Item $Dest).Length)
        return $true
    }
    if (Test-Path $Dest) {
        Remove-Item $Dest -Force
    }
    Write-Log "下载失败 $Url"
    return $false
}

function Save-First($Urls, [string]$Dest, [int]$Timeout = 60) {
    foreach ($url in $Urls) {
        $insecure = $url -like "*packagecontrol.io*"
        if (Save-Url -Url $url -Dest $Dest -Insecure:$insecure -Timeout $Timeout) {
            return $true
        }
    }
    return $false
}

function Get-PluginPythonTag([string]$DataDir) {
    $versionFile = Join-Path $DataDir "Packages\Default\.python-version"
    $version = "3.14"
    if (Test-Path $versionFile) {
        $text = (Get-Content $versionFile -Raw).Trim()
        if ($text) { $version = $text }
    }
    return "python" + ($version -replace "\.", "")
}

function Get-RepoZipUrls([string]$GitUrl, [string]$Ref) {
    $repo = $GitUrl -replace "\.git$", ""
    $refs = @()
    if ($Ref) {
        $refs += $Ref
    } else {
        $refs += @("main", "master")
    }
    $urls = @()
    foreach ($item in $refs) {
        $urls += "$repo/archive/refs/heads/$item.zip"
        $urls += "$repo/archive/refs/tags/$item.zip"
    }
    $all = @()
    foreach ($url in $urls) {
        $all += ($ProxyPrefix + $url)
        $all += $url
    }
    return $all
}

function Install-ZipPackage([string]$Name, [string]$GitUrl, [string]$Ref, [string]$Dest) {
    $zipPath = Join-Path $TempDir ("sublime-pkg-" + ($Name -replace "[^\w\-]", "_") + ".zip")
    $extractDir = Join-Path $TempDir ("sublime-pkg-" + ($Name -replace "[^\w\-]", "_"))
    if (Test-Path $extractDir) { Remove-Item $extractDir -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $extractDir | Out-Null

    $ok = $false
    foreach ($url in (Get-RepoZipUrls -GitUrl $GitUrl -Ref $Ref)) {
        Write-Log "下载插件 $Name <- $url"
        if (Save-Url -Url $url -Dest $zipPath -Timeout 120) {
            $ok = $true
            break
        }
    }
    if (-not $ok) {
        return $false
    }

    Expand-Archive -Path $zipPath -DestinationPath $extractDir -Force
    $root = Get-ChildItem $extractDir | Select-Object -First 1
    if (-not $root) {
        return $false
    }
    if (Test-Path $Dest) {
        Remove-Item $Dest -Recurse -Force
    }
    Move-Item $root.FullName $Dest
    return (Test-Path $Dest)
}

function Install-PackageControl([string]$DataDir) {
    $destDir = Join-Path $DataDir "Installed Packages"
    New-Item -ItemType Directory -Force -Path $destDir | Out-Null
    $dest = Join-Path $destDir "Package Control.sublime-package"
    if ((Test-Path $dest) -and ((Get-Item $dest).Length -gt 10000)) {
        Write-Log "Package Control 已存在，跳过下载"
        return
    }
    $tmp = Join-Path $TempDir "Package Control.sublime-package"
    $urls = @(
        "https://packagecontrol.io/Package%20Control.sublime-package",
        "https://github.com/sublimehq/package_control/releases/latest/download/Package.Control.sublime-package",
        "https://ghproxy.net/https://github.com/sublimehq/package_control/releases/latest/download/Package.Control.sublime-package"
    )
    if (-not (Save-First -Urls $urls -Dest $tmp -Timeout 90)) {
        Stop-Install "Package Control 下载失败，请检查网络后重试"
    }
    Copy-Item $tmp $dest -Force
    Write-Log "已安装 Package Control -> $dest"
}

function Install-Packages([string]$DataDir, $Manifest, [bool]$ForceInstall) {
    $packagesDir = Join-Path $DataDir "Packages"
    New-Item -ItemType Directory -Force -Path $packagesDir | Out-Null
    $failed = @()
    foreach ($item in $Manifest.packages) {
        $dest = Join-Path $packagesDir $item.name
        if ((Test-Path $dest) -and (-not $ForceInstall)) {
            Write-Log "插件已存在，跳过 $($item.name)"
            continue
        }
        $ref = $null
        if ($item.ref) { $ref = [string]$item.ref }
        elseif ($item.branch) { $ref = [string]$item.branch }
        if (-not (Install-ZipPackage -Name $item.name -GitUrl $item.url -Ref $ref -Dest $dest)) {
            $failed += $item.name
        }
    }
    if ($failed.Count -gt 0) {
        Stop-Install ("插件安装失败: " + ($failed -join ", "))
    }
}

function Copy-UserFiles([string]$DataDir, [bool]$ForceInstall) {
    $userDir = Join-Path $DataDir "Packages\User"
    New-Item -ItemType Directory -Force -Path $userDir | Out-Null
    Get-ChildItem $UserSrc -File | ForEach-Object {
        $dest = Join-Path $userDir $_.Name
        if ((Test-Path $dest) -and (-not $ForceInstall)) {
            Write-Log "保留已有用户配置 $($_.Name)"
            return
        }
        Copy-Item $_.FullName $dest -Force
        Write-Log "写入用户配置 $($_.Name)"
    }
}

function Copy-FormatterMenu([string]$DataDir) {
    $src = Join-Path $FilesDir "Formatter-Context.sublime-menu"
    $dest = Join-Path $DataDir "Packages\Formatter\Context.sublime-menu"
    if ((Test-Path $src) -and (Test-Path (Split-Path $dest -Parent))) {
        Copy-Item $src $dest -Force
        Write-Log "已写入精简中文 Formatter 右键菜单"
    }
}

function Test-LibInstalled([string]$Target, [string]$Name) {
    if (-not (Test-Path $Target)) { return $false }
    $key = ($Name -replace "-", "_").ToLower()
    foreach ($child in Get-ChildItem $Target) {
        $n = $child.Name.ToLower()
        if ($n.StartsWith($key) -and $n.EndsWith(".dist-info")) { return $true }
        if ($n -eq $key -or $n -eq $Name.ToLower()) { return $true }
    }
    return $false
}

function Select-Release($Item, [string]$PyVersion) {
    foreach ($rel in @($Item.releases)) {
        $pyvers = @($rel.python_versions)
        $plats = @($rel.platforms)
        if (-not $plats) { $plats = @("*") }
        if (($pyvers -notcontains $PyVersion) -and ($pyvers -notcontains "*")) { continue }
        $okPlat = $false
        foreach ($plat in $plats) {
            if ($plat -in @("*", "windows-x64", "windows")) { $okPlat = $true }
        }
        if (-not $okPlat) { continue }
        $url = ([string]$rel.url).ToLower()
        if ($url -like "*cp314t*" -or $url -like "*cp313t*") { continue }
        return $rel
    }
    return $null
}

function Install-Libraries([string]$DataDir, $Manifest) {
    $pyTag = Get-PluginPythonTag $DataDir
    $pyVersion = $pyTag.Substring(6)
    if ($pyVersion.Length -ge 2) {
        $pyVersion = $pyVersion.Substring(0, 1) + "." + $pyVersion.Substring(1)
    }
    $target = Join-Path $DataDir "Lib\$pyTag"
    New-Item -ItemType Directory -Force -Path $target | Out-Null

    $channelPath = Join-Path $TempDir "channel_v4.json"
    $channelUrls = @(
        "https://packagecontrol.github.io/channel/channel_v4.json",
        "https://packages.sublimetext.com/channel_v4.json",
        "https://ghproxy.net/https://raw.githubusercontent.com/packagecontrol/channel/main/channel_v4.json"
    )
    if (-not (Save-First -Urls $channelUrls -Dest $channelPath -Timeout 90)) {
        Stop-Install "channel_v4.json 下载失败，无法安装插件库"
    }

    $channel = Get-Content $channelPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $libs = @{}
    foreach ($repo in $channel.libraries_cache.PSObject.Properties) {
        foreach ($item in @($repo.Value)) {
            $libs[$item.name.ToLower()] = $item
        }
    }

    $cache = Join-Path $TempDir "sublime-wheels"
    New-Item -ItemType Directory -Force -Path $cache | Out-Null
    $queue = New-Object System.Collections.Generic.Queue[string]
    foreach ($name in @($Manifest.libraries)) { $queue.Enqueue($name) }
    $seen = @{}
    $failed = @()

    while ($queue.Count -gt 0) {
        $name = $queue.Dequeue()
        $key = $name.ToLower()
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        $item = $libs[$key]
        if (-not $item) { $item = $libs[($key -replace "_", "-")] }
        if (-not $item) {
            Write-Log "频道中没有库 $name"
            $failed += $name
            continue
        }
        if (Test-LibInstalled -Target $target -Name $item.name) {
            Write-Log "库已存在，跳过 $($item.name)"
        } else {
            $rel = Select-Release -Item $item -PyVersion $pyVersion
            if (-not $rel -or -not $rel.url) {
                Write-Log "没有匹配的库版本 $($item.name) python=$pyVersion"
                $failed += $item.name
                continue
            }
            $url = [string]$rel.url
            $filename = ($url.TrimEnd("/") -split "/")[-1]
            $dest = Join-Path $cache $filename
            $urls = @($url)
            if ($url -like "*github.com*" -or $url -like "*githubusercontent.com*") {
                $urls += ($ProxyPrefix + $url)
            }
            if (-not ((Test-Path $dest) -and ((Get-Item $dest).Length -gt 100))) {
                if (-not (Save-First -Urls $urls -Dest $dest -Timeout 90)) {
                    $failed += $item.name
                    continue
                }
            }
            Write-Log "解压库 $filename"
            $zipCopy = Join-Path $cache ($filename + ".zip")
            Copy-Item $dest $zipCopy -Force
            Expand-Archive -Path $zipCopy -DestinationPath $target -Force
        }

        Get-ChildItem $target -Directory -Filter "*.dist-info" | ForEach-Object {
            $meta = Join-Path $_.FullName "METADATA"
            if (-not (Test-Path $meta)) { return }
            $pkgName = $null
            $reqs = @()
            Get-Content $meta -Encoding UTF8 | ForEach-Object {
                # METADATA 用「字段: 值」，按第一个冒号切开，避免把冒号算进库名
                if ($_ -like "Name:*") { $pkgName = ($_ -split ":", 2)[1].Trim() }
                elseif ($_ -like "Requires-Dist:*") { $reqs += ($_ -split ":", 2)[1].Trim() }
            }
            if (-not $pkgName -or ($pkgName.ToLower() -ne $item.name.ToLower())) { return }
            foreach ($req in $reqs) {
                if ($req -like "*extra ==*") { continue }
                $dep = ($req -split "[<>=!~;\[]")[0].Trim()
                if ($dep -and (-not $seen.ContainsKey($dep.ToLower()))) {
                    $queue.Enqueue($dep)
                }
            }
        }
    }

    if ($failed.Count -gt 0) {
        Stop-Install ("依赖库安装失败: " + ($failed -join ", "))
    }
    Write-Log "依赖库已就绪 -> $target"
}

function Wait-ChineseMenu([string]$DataDir, [int]$Timeout = 40) {
    $menu = Join-Path $DataDir "Packages\Default\Main.sublime-menu"
    $deadline = (Get-Date).AddSeconds($Timeout)
    while ((Get-Date) -lt $deadline) {
        if ((Test-Path $menu) -and ((Get-Content $menu -Raw -Encoding UTF8) -like "*文件(F)*")) {
            Write-Log "中文菜单已生效"
            return
        }
        Start-Sleep -Seconds 2
    }
    Write-Log "等待中文菜单超时，稍后可再运行验收脚本"
}

if (-not (Test-Path $UserSrc)) {
    Stop-Install "缺少配置快照: $UserSrc"
}

$paths = Get-SublimePaths
Write-Log "Sublime 程序: $($paths.Exe)"
Write-Log "配置目录: $($paths.Data)"

Get-Process sublime_text -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 1
New-Item -ItemType Directory -Force -Path $paths.Data | Out-Null

$manifest = Get-Content $PackagesJson -Raw -Encoding UTF8 | ConvertFrom-Json
Install-PackageControl $paths.Data
Install-Packages -DataDir $paths.Data -Manifest $manifest -ForceInstall:$Force
Copy-UserFiles -DataDir $paths.Data -ForceInstall:$Force
Copy-FormatterMenu $paths.Data
Install-Libraries -DataDir $paths.Data -Manifest $manifest

if (-not $NoRestart) {
    Start-Process -FilePath $paths.Exe
    Wait-ChineseMenu $paths.Data
    Start-Sleep -Seconds 3
    Copy-FormatterMenu $paths.Data
}

Write-Log "安装完成，请继续运行验收"
