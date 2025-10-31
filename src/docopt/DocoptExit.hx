package docopt;

class DocoptExit extends haxe.Exception {

	public var collected:Array<Pattern>;
	public var left:Array<Pattern>;

	public function new(message:String, ?collected:Array<Pattern>, left:Array<Pattern>) {
		super( message );
		this.collected = collected ?? [];
		this.left = left ?? [];
	}
}
