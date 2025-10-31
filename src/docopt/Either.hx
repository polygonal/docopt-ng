package docopt;

class Either extends BranchPattern {

	public function new(...children:Pattern) {
		super(...children );
	}

	override function match(left:Array<Pattern>, ?collected:Array<Pattern>):Match {
		collected = collected ?? [];

		var outcomes = new Array<Match>();

		var outcome:Match = null;

		for( pattern in children ) {
			outcome = pattern.match( left, collected );
			if( outcome.matched ) {
				outcomes.push( outcome );
			}
		}
		if( outcomes.length > 0 ) {
			var best:Match = outcomes[0];
			for( i in 1...outcomes.length ) {
				if( outcome.left.length < best.left.length ) {
					best = outcome;
				}
			}
			return best;
		}
		return [false, left, collected];
	}

	override function flat(...types:Pattern):Array<Pattern> {
		return super.flat(...types );
	}
}
