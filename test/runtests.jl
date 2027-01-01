using LibGit2
using Mocking: Mocking, @patch, apply
using MyPkgTemplates
using PkgTemplates
using PkgTemplates: combined_view, getplugin, hasplugin, hook, render_file
using Test

Mocking.activate()

function check_doc_files(root)
    excludes = joinpath(dirname(root), "ignore")
    write(excludes, "docs/\n[Ll]ib\n")
    touch(joinpath(root, "docs", "Manifest.toml"))
    LibGit2.with(LibGit2.init(root)) do repo
        LibGit2.with(LibGit2.GitConfig(repo)) do config
            return LibGit2.set!(config, "core.excludesfile", excludes)
        end
        LibGit2.add!(repo, ".")
        LibGit2.with(LibGit2.GitIndex(repo)) do index
            @test findall("docs/src/man/installation.md", index) !== nothing
            @test findall("docs/src/lib/public.md", index) !== nothing
            @test findall("docs/src/lib/internals.md", index) !== nothing
            @test findall("docs/Manifest.toml", index) === nothing
        end
    end
end

@testset "MyPkgTemplates.jl" begin
    # Git validates the author even when we only render files on a CI runner.
    config = @patch LibGit2.getconfig(key, default) =
        key in ("user.name", "user.email") ? "test" : default

    mktempdir() do dir
        cd(dir) do
            t = apply(config) do
                build(; user="example-org", dir=dir, branch="release")
            end
            @test hasplugin(t, Coveralls)
            @test hasplugin(t, Codecov)
            @test hasplugin(t, Dependabot)
            names = map(p -> nameof(typeof(p)), t.plugins)
            @test :CompatHelper ∉ names
            @test :CirrusCI ∉ names

            pkg = "ExamplePackage"
            root = joinpath(dir, "$pkg.jl")
            for type in (
                Git,
                Readme,
                GitHubActions,
                AppVeyor,
                Dependabot,
                Formatter,
                MyPkgTemplates.MyDocs,
            )
                hook(getplugin(t, type), t, root)
            end
            readme = read(joinpath(root, "README.md"), String)
            @test occursin(
                "coveralls.io/repos/github/example-org/$pkg.jl/badge.svg?branch=release",
                readme,
            )
            @test occursin("codecov.io/gh/example-org/$pkg.jl/branch/release/", readme)
            @test !occursin(r"cirrus|/badges/release/coverage.svg|@ref|\{\{"i, readme)

            workflow = read(joinpath(root, ".github", "workflows", "CI.yml"), String)
            @test occursin("- 'release'", workflow)
            @test occursin("julia-actions/julia-processcoverage@", workflow)
            @test occursin("coverallsapp/github-action@", workflow)
            @test occursin("file: lcov.info", workflow)
            @test occursin("codecov/codecov-action@", workflow)
            @test occursin("files: lcov.info", workflow)
            @test occursin("steps.lcov.outputs.lines > 0", workflow)
            @test !occursin("<<", workflow)
            @test occursin(
                "julia_version: \"1.10\"", read(joinpath(root, ".appveyor.yml"), String)
            )
            @test occursin(
                "julia", read(joinpath(root, ".github", "dependabot.yml"), String)
            )
            @test read(joinpath(root, ".JuliaFormatter.toml"), String) == read(
                joinpath(@__DIR__, "..", "templates", ".JuliaFormatter.toml"), String
            )

            # Render Documenter's files without resolving a new docs environment.
            docs = getplugin(t, Documenter{GitHubActions})
            data = combined_view(docs, t, pkg)
            index = render_file(docs.index_md, data)
            make = render_file(docs.make_jl, data)
            @test occursin("https://github.com/example-org/$pkg.jl", index)
            @test occursin("devbranch=\"release\"", make)
            @test !occursin("{{", index * make)
            for (path, _, files) in walkdir(joinpath(root, "docs", "src")), file in files
                page = read(joinpath(path, file), String)
                @test occursin(file, make)
                @test !occursin(r"\{\{|\.jl\.jl", page)
            end
            @test occursin(
                "example-org/$pkg.jl/blob/release/",
                read(joinpath(root, "docs", "src", "developers", "style-guide.md"), String),
            )
            check_doc_files(root)
        end
    end
end
