class_name SecretSheet
extends Resource
## I segreti di un abitante con i loro indizi: un file per abitante in data/segreti/,
## scritto da tools/build_secrets.gd a partire da tools/segreti/<abitante>.gd.

@export var owner_id: StringName
@export var secrets: Array[Secret] = []
