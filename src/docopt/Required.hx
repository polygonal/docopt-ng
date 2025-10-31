package docopt;

class Required extends BranchPattern {

	public function new(...children:Pattern) {
		super(...children );
	}

	override function match(left:Array<Pattern>, ?collected:Array<Pattern>):Match {
		collected = collected ?? [];

		var originalCollected = collected;
		var originalLeft = left;

		for( pattern in children ) {
			var tuple = pattern.match( left, collected );
			var left_ = tuple.left;
			var collected_ = tuple.collected;

			if( !tuple.matched ) {
				return [false, originalLeft, originalCollected];
			}
			left = left_;
			collected = collected_;
		}
		return [true, left, collected];
	}

	override function flat(...types:Pattern):Array<Pattern> {
		return super.flat(...types );
	}
}
