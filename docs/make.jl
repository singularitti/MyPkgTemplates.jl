using Documenter
using MyPkgTemplates
using PkgTemplates: gen_file, render_file

DocMeta.setdocmeta!(MyPkgTemplates, :DocTestSetup, :(using MyPkgTemplates); recursive=true)

# Preview the Markdown templates without overwriting the sources in docs/src.
mktempdir() do source
    user = MyPkgTemplates.DEFAULT_USER
    data = Dict(
        "PKG" => "MyPkgTemplates",
        "USER" => user,
        "REPO" => "github.com/$user/MyPkgTemplates.jl",
        "BRANCH" => "main",
        "branch" => "main",
    )
    src = joinpath(@__DIR__, "src")
    for (dir, _, files) in walkdir(src), file in files
        path = joinpath(dir, file)
        gen_file(joinpath(source, relpath(path, src)), render_file(path, data))
    end

    # The raw @meta block still contains the package name placeholder.
    if "--doctest" in ARGS
        return doctest(MyPkgTemplates; manual=source)
    end

    return makedocs(;
        source=source,
        modules=[MyPkgTemplates],
        sitename="MyPkgTemplates.jl",
        remotes=nothing,
        format=Documenter.HTML(;
            prettyurls=get(ENV, "CI", "false") == "true",
            repolink="https://github.com/$user/MyPkgTemplates.jl",
            edit_link=nothing,
        ),
        pages=[
            "Home" => "index.md",
            "Manual" => [
                "Installation Guide" => "man/installation.md",
                "Troubleshooting" => "man/troubleshooting.md",
            ],
            "Reference" =>
                ["Public API" => "lib/public.md", "Internals" => "lib/internals.md"],
            "Developer Docs" => [
                "Contributing" => "developers/contributing.md",
                "Style Guide" => "developers/style-guide.md",
                "Design Principles" => "developers/design-principles.md",
            ],
        ],
    )
end
