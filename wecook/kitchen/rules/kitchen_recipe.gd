extends Resource

const PEPPER := 1
const MUSHROOM := 2

@export var title: String
@export var ingredients: String
@export_flags("Pepper", "Mushroom") var components: int
@export_range(1, 1000) var points := 100
