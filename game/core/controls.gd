extends RefCounted
const ACTIONS={
	"north":["向前",KEY_W],"south":["向后",KEY_S],"west":["向左",KEY_A],"east":["向右",KEY_D],
	"act":["互动",KEY_SPACE],"fight":["攻击",KEY_F],"dodge":["闪避",KEY_SHIFT],"light":["灯火",KEY_R],
	"bag":["背包",KEY_B],"craft":["手作",KEY_C],"map":["地图",KEY_M],"guide":["手记",KEY_J],
	"leftcam":["向左转镜头",KEY_Q],"rightcam":["向右转镜头",KEY_E],"turn":["旋转建筑",KEY_T],"hide":["隐藏界面",KEY_H],
	"talent":["使用本领",KEY_V],"profile":["旅人专长",KEY_K]
}

static func legal(code:int)->bool:
	if code in [KEY_NONE,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_F1,KEY_F5,KEY_F11,KEY_TAB,KEY_I,KEY_CTRL,KEY_ALT,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:return false
	if code in range(KEY_0,KEY_9+1):return false
	return code>0 and code<KEY_UNKNOWN and not OS.get_keycode_string(code).is_empty()

static func sanitized(overrides:Dictionary)->Dictionary:
	var result={}
	var seen={}
	for action in ACTIONS:
		var key=overrides.get(action,ACTIONS[action][1])
		if typeof(key)!=TYPE_INT or not legal(key) or seen.has(key):return {}
		seen[key]=true
		if key!=ACTIONS[action][1]:result[action]=key
	return result
