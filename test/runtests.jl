# Offline tests for the renaming logic (no API call is made).
# Run: julia test/runtests.jl   (needs HTTP, JSON and FileIO, as the script does)
using Test
include(joinpath(@__DIR__, "..", "renamer.jl"))

const CAPTIONS = Dict{String,Any}()
get_caption(path) = CAPTIONS[basename(path)]

function run_on(captions)
    dir = mktempdir()
    for f in keys(captions)
        write(joinpath(dir, f), f)  # each file holds its own original name
    end
    empty!(CAPTIONS); merge!(CAPTIONS, captions)
    init(dir)
    return Dict(f => read(joinpath(dir, f), String) for f in readdir(dir))
end

@testset "renamer" begin
    @testset "two images with the same caption" begin
        r = run_on(Dict("a.jpg" => "a cat", "b.jpg" => "a cat", "c.jpg" => "a dog"))
        @test r == Dict("a cat.jpg" => "a.jpg", "a cat (2).jpg" => "b.jpg", "a dog.jpg" => "c.jpg")
    end
    @testset "running twice leaves renamed images alone" begin
        r = run_on(Dict("a cat.jpg" => "a cat", "z.jpg" => "a dog"))
        @test r == Dict("a cat.jpg" => "a cat.jpg", "a dog.jpg" => "z.jpg")
    end
    @testset "caption equal to another image's name does not overwrite it" begin
        r = run_on(Dict("a.jpg" => "b", "b.jpg" => "a dog"))
        @test r == Dict("b (2).jpg" => "a.jpg", "a dog.jpg" => "b.jpg")
    end
    @testset "path separator in a caption" begin
        r = run_on(Dict("a.jpg" => "AC/DC poster"))
        @test r == Dict("AC-DC poster.jpg" => "a.jpg")
    end
    @testset "a caption too long for a file name skips only that image" begin
        # ENAMETOOLONG used to propagate to main's catch and end the run, so
        # every later image stayed unrenamed.
        r = run_on(Dict("a.jpg" => "x"^300, "b.jpg" => "a dog"))
        @test r == Dict("a.jpg" => "a.jpg", "a dog.jpg" => "b.jpg")
    end
    @testset "extension case is kept" begin
        r = run_on(Dict("a.JPG" => "a cat"))
        @test r == Dict("a cat.JPG" => "a.JPG")
    end
end
