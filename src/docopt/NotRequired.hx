package docopt;

class NotRequired extends BranchPattern {

	public function new(...children:Pattern) {
		super(...children );
	}

	override function match(left:Array<Pattern>, ?collected:Array<Pattern>):Match {
		collected = collected ?? [];

		for( pattern in children ) {
			var tuple = pattern.match( left, collected );
			left = tuple.left;
			collected = tuple.collected;
		}
		return [true, left, collected];
	}

	override function flat(...types:Pattern):Array<Pattern> {
		return super.flat(...types );
	}
}
