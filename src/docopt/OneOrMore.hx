package docopt;

class OneOrMore extends BranchPattern {

	public function new(...children:Pattern) {
		super(...children );
	}

	override function match(left:Array<Pattern>, ?collected:Array<Pattern>):Match {
		assert( children.length == 1 );
		collected = collected ?? [];

		var originalCollected = collected;
		var originalLeft = left;
		var lastLeft = null;
		var matched = true;
		var times = 0;

		while( matched ) {
			var tuple = children[0].match( left, collected );

			matched = tuple.matched;
			left = tuple.left;
			collected = tuple.collected;

			times += matched ? 1 : 0;
			if( lastLeft == left ) {
				break;
			}
			lastLeft = left;
		}
		if( times >= 1 ) {
			return [true, left, collected];
		}
		return [false, originalLeft, originalCollected];
	}

	override function flat(...types:Pattern):Array<Pattern> {
		return super.flat(...types );
	}
}
