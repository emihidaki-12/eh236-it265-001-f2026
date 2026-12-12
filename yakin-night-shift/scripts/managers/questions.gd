extends RefCounted

const CARDS := [
	"Is it sweet or salty?",
	"Is it usually served hot or cold?",
	"What is its texture?",
	"Describe it using one word.",
	"Would you eat it for breakfast?",
	"Is it something you would microwave?",
	"What would you drink with it?",
	"Is it crunchy or soft?"
]
const LIMIT := 150

# Public match data only. A new board gets a fresh history.
var asked_turn := -1
var target := 0
var prompt := ""
var history := []


func eligible(board, asker: int) -> Array:
	var result := []
	if asked_turn == board.turn or board.must_leave(asker):
		return result
	for id in board.locations:
		if id != asker and board.locations[id] == board.locations[asker]:
			result.append(id)
	return result


func valid_answer(text: String) -> bool:
	return text.length() <= LIMIT and not text.strip_edges().is_empty()


func begin(serial: int, player: int, question: String) -> void:
	asked_turn = serial
	target = player
	prompt = question


func complete(round_number: int, asker: String, respondent: String, answer: String) -> void:
	history.append({
		"round": round_number, "asker": asker, "respondent": respondent,
		"question": prompt, "answer": answer
	})
	target = 0
	prompt = ""
