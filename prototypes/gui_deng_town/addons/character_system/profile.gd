@tool
class_name CharacterProfile
extends Resource
## Animation tracks are relative to the model root. Empty source uses native paths.
@export var model_scene: PackedScene
@export_range(.01,10.,.01) var model_scale := 1.
## Override only textured metallic surfaces on the local instance.
@export var matte_textures := false
## Use authored vertex pigments even if a shared imported material omitted them.
@export var vertex_pigments := false
@export var offset := Vector3.ZERO
@export_range(-180.,180.,1.,"degrees") var yaw := 0.
@export var skeleton_path: NodePath
@export var player_path: NodePath
@export var bone_map: BoneMap
@export_group("Actions")
@export var library: AnimationLibrary
@export var source_scene: PackedScene
@export var source_map: BoneMap
@export var actions: Dictionary[String,String] = {"idle":"Idle","walk":"Walk","run":"Run","jump":"Jump"}
@export var required_actions := PackedStringArray()
## Freeze the first pose if a static pose doubles as idle.
@export var freeze_idle := false
@export_group("Sockets and IK")
@export var sockets: Dictionary[String,String] = {"left_hand":"LeftHand","right_hand":"RightHand","head":"Head","left_foot":"LeftFoot","right_foot":"RightFoot"}
@export var socket_offsets: Dictionary[String,Transform3D] = {}
@export var required_sockets := PackedStringArray()
@export_range(0.,1.,.01) var ik_weight := 1.
@export var arm_pole := Vector3(0,-1,-.35)
@export var knee_pole := Vector3.BACK
@export var head_forward := Vector3.BACK
@export var plant_feet := false
## Extra clearance behind the sole for trailing cuffs at tread edges.
@export_range(0.,.15,.005,"suffix:m") var cuff_margin := 0.
@export var compact_sole := false
@export_flags_3d_physics var floor_mask := 1
@export_range(0.,.4,.005,"suffix:m") var ankle_height := .09
@export_group("Player")
@export_range(.25,4.,.01,"suffix:m") var capsule_height := 1.64
@export_range(.05,1.,.01,"suffix:m") var capsule_radius := .29
@export_range(.1,4.,.01,"suffix:m") var camera_height := 1.48
@export_range(0.,2.,.01,"suffix:m") var shoulder := .57
@export_range(.1,4.,.01,"suffix:m") var interaction_height := 1.16
@export_group("Adaptation")
@export var auto_fit := false
const Motion = preload("motion.gd")
@export var motion: Motion
## Per-target local Euler corrections in degrees, keyed by humanoid bone role.
@export var pose_adjustments: Dictionary[String,Vector3] = {}
## Stable per-model arm swing and shoulder timing. Zero preserves the authored gait.
@export var gait_seed := 0
@export var align_arms := true

@export_group("Sleeve clearance")
## Upper arm abduction and forearm spread in degrees for the default walk.
@export var walk_clearance := Vector2.ZERO
## Upper arm abduction and outward forearm yaw in degrees for the default run.
@export var run_clearance := Vector2.ZERO
