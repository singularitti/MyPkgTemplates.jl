module MyPkgTemplates

using PkgTemplates
using PkgTemplates:
    Plugin,
    default_branch,
    gen_file,
    hasplugin,
    pkg_name,
    render_file,
    @plugin,
    @with_kw_noshow

import PkgTemplates: gitignore, hook, user_view

export build

const DEFAULT_USER = "singularitti"

template_file(parts...) = normpath(joinpath(@__DIR__, "..", parts...))

@plugin struct MyDocs <: Plugin
    installation_md::String = "docs/src/man/installation.md"
    troubleshooting_md::String = "docs/src/man/troubleshooting.md"
    public_md::String = "docs/src/lib/public.md"
    internals_md::String = "docs/src/lib/internals.md"
    contributing_md::String = "docs/src/developers/contributing.md"
    style_md::String = "docs/src/developers/style-guide.md"
    design_md::String = "docs/src/developers/design-principles.md"
end

# LibGit2 only negates a global exclusion if the local file also matches it.
# Keep each pair together because PkgTemplates sorts the ignore entries.
gitignore(::MyDocs) = ["/docs/\n!/docs/", "/docs/src/lib/\n!/docs/src/lib/"]

function user_view(::Readme, t::Template, ::AbstractString)
    hasplugin(t, MyDocs) || return Dict{String,Any}()
    return Dict("USER" => t.user, "branch" => default_branch(t))
end
function user_view(p::AppVeyor, t::Template, pkg::AbstractString)
    hasplugin(t, MyDocs) || return Dict{String,Any}()
    # The upstream template inserts these values unquoted. YAML can read 1.10 as 1.1.
    data = PkgTemplates.view(p, t, pkg)
    return Dict(key => repr.(data[key]) for key in ("VERSIONS", "ALLOW_FAILURES"))
end

function hook(p::MyDocs, t::Template, pkg_dir::AbstractString)
    data = Dict("USER" => t.user, "PKG" => pkg_name(pkg_dir), "branch" => default_branch(t))
    for field in fieldnames(MyDocs)
        path = getfield(p, field)
        gen_file(joinpath(pkg_dir, path), render_file(template_file(path), data))
    end
end

"""
    build(; user=DEFAULT_USER, dir="~/.julia/dev", branch="main")

Return a PkgTemplates template for a Julia package hosted on GitHub.
Call the template with a package name to create the package in `dir`.
The repository links and CI workflows use the specified GitHub owner and default branch.

Enable the new repository on Coveralls and Codecov to populate the coverage badges.
GitHub Actions sends the same LCOV report to both services using the built-in GitHub
token for Coveralls and OpenID Connect for Codecov.
"""
function build(; user=DEFAULT_USER, dir="~/.julia/dev", branch="main")
    return Template(;
        user=user,
        dir=dir,
        plugins=[
            Git(; branch=branch),
            GitHubActions(;
                file=template_file("templates", "CI.yml"),
                x86=true,
                osx=true,
                windows=true,
                extra_versions=["1.10", "1.13", "pre", "nightly"],
            ),
            AppVeyor(; x86=true, extra_versions=["1.10", "1.12", "nightly"]),
            GitLabCI(; extra_versions=["1.10", "1.11", "1.13", "1.14-rc"]),
            RegisterAction(),
            BlueStyleBadge(),
            ColPracBadge(),
            TagBot(),
            Dependabot(),
            License(),
            Codecov(),
            Coveralls(),
            Documenter{GitHubActions}(;
                make_jl=template_file("templates", "make.jlt"),
                index_md=template_file("docs", "src", "index.md"),
            ),
            Readme(; file=template_file("README.md")),
            MyDocs(),
            Formatter(; file=template_file("templates", ".JuliaFormatter.toml")),
            PkgBenchmark(),
        ],
    )
end

end
