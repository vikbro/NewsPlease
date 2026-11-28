extends Node
## EventBus (Autoload) - signals only, no logic, no state.
##
## Best practice (Godot 4 Best Practices, Ch. 6 "Exploring the Event Bus
## Pattern" / "Call Down, Signal Up, Event Out"): unrelated systems talk through
## typed global signals instead of reaching through the Scene Tree.
## Used here for fire-and-forget events such as toasts and future SFX hooks.

## Ask whoever shows toasts (Main) to display a short message.
signal toast_requested(text: String)

## An article was put on / taken off the newspaper canvas (hook for SFX later).
signal article_placed(news_id: String, size_code: String)
signal article_removed(news_id: String)

## A decision memo was answered (hook for SFX / analytics later).
signal decision_resolved(decision_id: String, accepted: bool)
