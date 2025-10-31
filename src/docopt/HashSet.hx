package docopt;

class HashSet {

	public final values = new haxe.ds.StringMap<Pattern>();

	public function new(...values:Pattern) {
		for( i in values ) {
			add( i );
		}
	}

	public function toArray():Array<Pattern> {
		return Lambda.array( values );
	}

	public function add(v:Pattern) {
		values.set( v.hash(), v );
	}

	public function has(v:Pattern):Bool {
		return values.exists( v.hash() );
	}

	public function equals(other:HashSet):Bool {
		if( Lambda.count( values ) != Lambda.count( other.values ) ) {
			return false;
		}
		for( v in values ) {
			if( !other.values.exists( v.hash() ) ) {
				return false;
			}
		}
		return true;
	}
}
