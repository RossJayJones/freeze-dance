extends "res://scripts/speech.gd"
## Test only: writes down what would be spoken, since this machine may have no voice

var heard := []

func say(text: String):
	heard.append(text)
