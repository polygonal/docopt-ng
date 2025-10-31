function main() {
	var runner = new utest.Runner();
	utest.ui.Report.create( runner );

	runner.addCase( new TestDocopt() );
	runner.addCase( new TestDocoptNg() );
	runner.run();
}
