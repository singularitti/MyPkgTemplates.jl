# Troubleshooting

```@contents
Pages = ["troubleshooting.md"]
Depth = 2:2
```

This page lists possible errors you may encounter and provides tips on how to fix them.
If you have any questions about how to use this code, feel free to
[discuss them with us](https://github.com/{{{USER}}}/{{{PKG}}}.jl/discussions).

If you have additional tips, please either
[report an issue](https://github.com/{{{USER}}}/{{{PKG}}}.jl/issues/new) or
[submit a pull request](https://github.com/{{{USER}}}/{{{PKG}}}.jl/compare) with suggestions.

## Cannot find the Julia executable

Ensure that Julia is installed in your environment. Please download the latest
[stable version](https://julialang.org/downloads/manual-downloads/#current_stable_release) for your platform.
We recommend using [Juliaup](https://github.com/JuliaLang/juliaup).

If you prefer not to install Juliaup, download the corresponding binaries instead.
Add the directory containing the Julia executable to your
[`$PATH` environment variable](https://en.wikipedia.org/wiki/PATH_(variable))
or create a symbolic link to the executable in a directory already on `$PATH`.

On clusters like
[Comet](https://www.sdsc.edu/news/2021/PR20210419_water_cycle.html)
or [Expanse](https://www.sdsc.edu/services/hpc/expanse/index.html),
check whether Julia is installed as a module. If the module is named `julia`,
run `module load julia` to use it. If Julia is unavailable, you should either
install it yourself or contact your system administrator.

See [Installation Guide](@ref) for more information.

## Julia starts slowly

First, we recommend downloading the latest version of Julia using Juliaup. Usually, the
latest version has the best performance.

For simple, one-time tasks in Julia, you can start the Julia REPL with

```bash
julia --compile=min
```

to minimize compilation or

```bash
julia --optimize=0
```

to minimize optimizations. Or you could make a system image and run with

```bash
julia --sysimage custom-image.so
```

See [Fredrik Ekre's talk](https://youtu.be/IuwxE3m0_QQ?t=313) for details.
