class_name TopicBook
extends Resource
## Gli argomenti di cui si può parlare con un NPC (vedi DialogueTopic).
## Uno per NPC in data/dialogue/argomenti/<npc_id>.tres.

@export var topics: Array[DialogueTopic] = []


func find(topic_id: StringName) -> DialogueTopic:
	for t in topics:
		if t.id == topic_id:
			return t
	return null
