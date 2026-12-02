extends Node

var current_dialogue_cue: String
var current_dialogue_resource: DialogueResource

var current_camera: Camera2D
var current_animation_player: AnimationPlayer


func set_dialogue_resource(resource: DialogueResource):
	current_dialogue_resource = resource


func set_dialogue_cue(cue: String):
	current_dialogue_cue = cue


func play_dialogue():
	if current_dialogue_resource == null:
		push_error("[CutsceneManager] current_dialogue_resource is null for cue: %s" % current_dialogue_cue)
		return
	print("Playing dialogue: %s" % current_dialogue_resource)
	DialogueManager.show_dialogue_balloon(current_dialogue_resource, current_dialogue_cue, [self])


func pause_to_play_cutscene_anim(animation_name: String) -> void:
	current_animation_player.play(animation_name)
	await current_animation_player.animation_finished


func play_cutscene_anim(animation_name: String) -> void:
	current_animation_player.play(animation_name)


func wait_for_cutscene_anim(animation_name: String) -> void:
	if current_animation_player.is_playing() and current_animation_player.current_animation == animation_name:
		await current_animation_player.animation_finished


func cam_follow_player(is_following: bool):
	current_camera.following_player = is_following
