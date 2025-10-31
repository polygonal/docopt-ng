@:autoBuild(CLI.build())
abstract class CLI {

	function new() {
		try {
			setArgs( docopt.Docopt.parse( getDoc(), Sys.args(), {
				defaultHelp : true,
				version : getVersion(),
				completion : true
			} ) );
			run();
		} catch (e) {
			Sys.println( e.message );
		}
	}

	abstract function getVersion():String;

	abstract function run():Void;

	abstract function getDoc():String;

	abstract function setArgs(v:Dynamic):Void;
}
