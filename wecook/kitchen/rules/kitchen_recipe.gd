extends Resource

const PEPPER := 1
const MUSHROOM := 2

@export var title: String
@export var ingredients: String
@export_flags("Pepper", "Mushroom", "Fish", "Shrimp", "Cucumber", "Rice", "Nori", "Pasta", "Sauce", "Lettuce", "Tomato", "Fries", "Nuggets", "Beef", "Seared Fish", "Seared Shrimp", "Sauteed Mushroom", "Wrap") var components: int
@export_range(1, 1000) var points := 100

const FISH := 4
const SHRIMP := 8
const CUCUMBER := 16
const RICE := 32
const NORI := 64
const FISH_ROLL := FISH | RICE | NORI
const CUCUMBER_ROLL := CUCUMBER | RICE | NORI
const PASTA := 128
const SAUCE := 256
const LETTUCE := 512
const TOMATO := 1024
const FRIES := 2048
const NUGGETS := 4096
const BEEF := 8192
const SEARED_FISH := 16384
const SEARED_SHRIMP := 32768
const SAUTEED_MUSHROOM := 65536
const WRAP := 131072
const TOMATO_PASTA := PASTA | SAUCE
const SALAD := LETTUCE
const TOMATO_SALAD := LETTUCE | TOMATO
const GARDEN_SALAD := LETTUCE | TOMATO | CUCUMBER
const COMBO := FRIES | NUGGETS
const BEEF_PASTA := PASTA | BEEF
const SEAFOOD_PASTA := PASTA | SEARED_FISH | SEARED_SHRIMP
const MUSHROOM_PASTA := PASTA | SAUTEED_MUSHROOM
const BEEF_WRAP := RICE | WRAP | BEEF
const MUSHROOM_WRAP := RICE | WRAP | SAUTEED_MUSHROOM
const VALID := [PEPPER, MUSHROOM, PEPPER | MUSHROOM, FISH, SHRIMP, FISH_ROLL, CUCUMBER_ROLL, TOMATO_PASTA, SALAD, TOMATO_SALAD, GARDEN_SALAD, FRIES, NUGGETS, COMBO, BEEF_PASTA, SEAFOOD_PASTA, MUSHROOM_PASTA, BEEF_WRAP, MUSHROOM_WRAP]
