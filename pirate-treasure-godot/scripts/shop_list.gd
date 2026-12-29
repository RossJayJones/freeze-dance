extends RefCounted
## What's for sale on the My ship screen: [name, price]. The look of each is in sea_art.gd.

const ROWS := ["sail", "flag", "hull"]
const NAMES := {sail = "Sails", flag = "Flags", hull = "Paint"}
const FIRST := {sail = "star", flag = "pennant", hull = "red"}
const ITEMS := {
	sail = {star = ["Star sail", 0], stripes = ["Red stripes", 8], sun = ["Sun sail", 10], blue = ["Blue sail", 12], green = ["Green stripes", 12], rainbow = ["Rainbow sail", 20]},
	flag = {pennant = ["Little flag", 0], heart = ["Heart flag", 5], star = ["Star flag", 6], checks = ["Check flag", 8], rainbow = ["Rainbow flag", 10]},
	hull = {red = ["Red paint", 0], blue = ["Blue paint", 8], green = ["Green paint", 8], purple = ["Purple paint", 10], gold = ["Gold paint", 15]}}
