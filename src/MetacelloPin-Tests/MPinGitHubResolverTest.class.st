"
I test `MPinGitHubResolver` offline, with local Zinc servers in place of api.github.com and
raw.githubusercontent.com.
"
Class {
	#name : #MPinGitHubResolverTest,
	#superclass : #TestCase,
	#instVars : [
		'servers',
		'requests'
	],
	#category : #'MetacelloPin-Tests'
}

{ #category : #running }
MPinGitHubResolverTest >> reference [

	^ MPinReference fromString: 'github://newapplesho/NeoYAML:v0.1.5/src'
]

{ #category : #running }
MPinGitHubResolverTest >> resolverAnswering: aBlock [

	^ MPinGitHubResolver new
		  token: 'SECRET';
		  apiUrl: (self serverAnswering: aBlock) rawUrl: (self serverAnswering: aBlock);
		  yourself
]

{ #category : #running }
MPinGitHubResolverTest >> serverAnswering: aBlock [

	| server |
	server := (ZnServer on: 0)
		          delegate: (ZnValueDelegate with: [ :request |
						           requests add: request.
						           aBlock value: request ]);
		          start;
		          yourself.
	servers add: server.
	^ 'http://127.0.0.1:' , server serverSocket port printString
]

{ #category : #running }
MPinGitHubResolverTest >> setUp [

	super setUp.
	servers := OrderedCollection new.
	requests := OrderedCollection new
]

{ #category : #running }
MPinGitHubResolverTest >> tearDown [

	servers do: [ :each | each stop ].
	super tearDown
]

{ #category : #'tests-api' }
MPinGitHubResolverTest >> testDoesNotFollowRedirects [

	| elsewhere resolver |
	elsewhere := self serverAnswering: [ :request | ZnResponse ok: (ZnEntity text: 'x') ].
	resolver := self resolverAnswering: [ :request |
		            ZnResponse redirect: elsewhere , '/leak' ].
	self should: [ resolver resolve: self reference ] raise: MPinError.
	self deny: (requests anySatisfy: [ :each | each url path = 'leak' ])
]

{ #category : #'tests-raw' }
MPinGitHubResolverTest >> testFetchMissingBaselineAnswersNil [

	| resolver |
	resolver := self resolverAnswering: [ :request | ZnResponse notFound: request url ].
	self assert:
		(resolver fetch: self reference baselineNamed: 'NeoYAML' at: 'abc') isNil
]

{ #category : #'tests-raw' }
MPinGitHubResolverTest >> testFetchReadsBaselineWithoutToken [

	| resolver |
	resolver := self resolverAnswering: [ :request |
		            ZnResponse ok: (ZnEntity text: 'source') ].
	self
		assert: (resolver fetch: self reference baselineNamed: 'NeoYAML' at: 'abc')
		equals: 'source'.
	self
		assert: requests last url pathPrintString
		equals: '/newapplesho/NeoYAML/abc/src/BaselineOfNeoYAML/BaselineOfNeoYAML.class.st'.
	self deny: (requests last headers includesKey: 'Authorization')
]

{ #category : #'tests-api' }
MPinGitHubResolverTest >> testResolveSendsTokenAndAsksForSha [

	| resolver |
	resolver := self resolverAnswering: [ :request |
		            ZnResponse ok: (ZnEntity text: MPinTestFixtures shaB , String lf) ].
	self assert: (resolver resolve: self reference) equals: MPinTestFixtures shaB.
	self
		assert: requests last url pathPrintString
		equals: '/repos/newapplesho/NeoYAML/commits/v0.1.5'.
	self assert: (requests last headers at: 'Authorization') equals: 'Bearer SECRET'.
	self
		assert: (requests last headers at: 'Accept')
		equals: 'application/vnd.github.sha'
]

{ #category : #'tests-api' }
MPinGitHubResolverTest >> testUnsuccessfulAnswerSignalsError [

	| resolver |
	resolver := self resolverAnswering: [ :request | ZnResponse notFound: request url ].
	self should: [ resolver resolve: self reference ] raise: MPinError
]

{ #category : #'tests-api' }
MPinGitHubResolverTest >> testListTagsReadsNamesAndCommits [

	| resolver tags |
	resolver := self resolverAnswering: [ :request |
		            ZnResponse ok: (ZnEntity text: '[{"name":"v0.1.5","commit":{"sha":"'
				             , MPinTestFixtures shaB , '","url":null}},{"name":"v0.1.6"}]') ].
	tags := resolver tagsOf: self reference.
	self assert: tags equals: { ('v0.1.5' -> MPinTestFixtures shaB) }.
	self assert: requests last url pathPrintString equals: '/repos/newapplesho/NeoYAML/tags'.
	self assert: (requests last url queryAt: 'per_page') equals: '100'.
	self assert: (requests last headers at: 'Authorization') equals: 'Bearer SECRET'
]

{ #category : #'tests-api' }
MPinGitHubResolverTest >> testListTagsReadsEveryPage [

	| resolver full |
	full := '[' , (',' join: ((1 to: 100) collect: [ :index |
			          '{"name":"v1.' , index printString , '","commit":{"sha":"'
			          , MPinTestFixtures shaA , '"}}' ])) , ']'.
	resolver := self resolverAnswering: [ :request |
		            ZnResponse ok: (ZnEntity text: ((request url queryAt: 'page') = '1'
					              ifTrue: [ full ]
					              ifFalse: [ '[]' ])) ].
	self assert: (resolver tagsOf: self reference) size equals: 100.
	self
		assert: (requests collect: [ :each | each url queryAt: 'page' ]) asArray
		equals: #( '1' '2' )
]

{ #category : #'tests-api' }
MPinGitHubResolverTest >> testAnswerCannotCreateObjects [

	| resolver |
	resolver := self resolverAnswering: [ :request |
		            ZnResponse ok: (ZnEntity text: 'Point[1,2]') ].
	self should: [ resolver defaultBranchOf: self reference ] raise: MPinError.
	self should: [ resolver tagsOf: self reference ] raise: MPinError
]

{ #category : #'tests-raw' }
MPinGitHubResolverTest >> testFetchFileTreeReadsEveryMethod [

	| resolver files listing |
	listing := '[{"name":"baseline..st","type":"file"},{"name":"baselinecommon..st","type":"file"},'
	           , '{"name":"../evil.st","type":"file"},{"name":"sub","type":"dir"}]'.
	resolver := self resolverAnswering: [ :request |
		            (request url pathPrintString includesSubstring: '/contents/')
			            ifTrue: [ ZnResponse ok: (ZnEntity text: listing) ]
			            ifFalse: [
			            ZnResponse ok: (ZnEntity text: 'baselines' , String lf , request url segments last) ] ].
	files := resolver fetchFileTree: self reference baselineNamed: 'NeoYAML' at: 'abc'.
	self assert: files size equals: 2.
	self
		assert: (requests first url pathPrintString)
		equals: '/repos/newapplesho/NeoYAML/contents/src/BaselineOfNeoYAML.package/BaselineOfNeoYAML.class/instance'.
	self assert: (requests first url queryAt: 'ref') equals: 'abc'.
	self
		assert: requests last url pathPrintString
		equals:
		'/newapplesho/NeoYAML/abc/src/BaselineOfNeoYAML.package/BaselineOfNeoYAML.class/instance/baselinecommon..st'.
	self deny: (requests last headers includesKey: 'Authorization')
]

{ #category : #'tests-raw' }
MPinGitHubResolverTest >> testFetchFileTreeFallsBackToBaselineMethod [

	| resolver files |
	resolver := self resolverAnswering: [ :request |
		            (request url pathPrintString includesSubstring: '/contents/')
			            ifTrue: [ ZnResponse notFound: request url ]
			            ifFalse: [ ZnResponse ok: (ZnEntity text: 'baselines') ] ].
	files := resolver fetchFileTree: self reference baselineNamed: 'NeoYAML' at: 'abc'.
	self assert: files equals: #( 'baselines' ).
	self assert: (requests last url pathPrintString endsWith: '/instance/baseline..st')
]

{ #category : #'tests-api' }
MPinGitHubResolverTest >> testNoConnectionSignalsError [

	| resolver |
	resolver := self resolverAnswering: [ :request | ZnResponse notFound: request url ].
	servers do: [ :each | each stop ].
	{
		[ resolver resolve: self reference ].
		[ resolver fetch: self reference baselineNamed: 'NeoYAML' at: 'abc' ].
		[ resolver fetchFileTree: self reference baselineNamed: 'NeoYAML' at: 'abc' ] } do: [ :each |
			self
				should: each
				raise: MPinError
				withExceptionDo: [ :error | self deny: error class equals: MPinNotFoundError ] ]
]

{ #category : #'tests-api' }
MPinGitHubResolverTest >> testTellsMissingFromRefused [

	| code resolver |
	code := 200.
	resolver := self resolverAnswering: [ :request |
		            (ZnResponse ok: (ZnEntity text: 'x'))
			            statusLine: (ZnStatusLine code: code);
			            yourself ].
	#( 404 409 422 ) do: [ :each |
			code := each.
			self should: [ resolver resolve: self reference ] raise: MPinNotFoundError ].
	#( 403 429 500 503 ) do: [ :each |
			code := each.
			self
				should: [ resolver resolve: self reference ]
				raise: MPinError
				withExceptionDo: [ :error | self deny: error class equals: MPinNotFoundError ].
			self
				should: [ resolver fetch: self reference baselineNamed: 'NeoYAML' at: 'abc' ]
				raise: MPinError ]
]

{ #category : #'tests-api' }
MPinGitHubResolverTest >> testFollowsRenamedRepository [
	"GitHub redirects the old name to /repositories/<id> on the same host."

	| resolver api |
	api := self serverAnswering: [ :request |
		       request url firstPathSegment = 'repositories'
			       ifTrue: [ ZnResponse ok: (ZnEntity text: MPinTestFixtures shaA) ]
			       ifFalse: [
					       ZnResponse redirect: 'http://' , (request headers at: 'Host')
							       , '/repositories/42/commits/v0.1.5' ] ].
	resolver := MPinGitHubResolver new
		            token: 'SECRET';
		            apiUrl: api rawUrl: api;
		            yourself.
	self assert: (resolver resolve: self reference) equals: MPinTestFixtures shaA
]

{ #category : #'tests-raw' }
MPinGitHubResolverTest >> testReadsSourceInAnotherEncoding [
	"16rE9 is an accented e in Latin-1 and not valid UTF-8."

	| resolver source |
	resolver := self resolverAnswering: [ :request |
		            ZnResponse ok: (ZnEntity
				             with: #[ 99 97 102 233 ]
				             type: (ZnMimeType fromString: 'text/plain;charset=utf-8')) ].
	source := resolver fetch: self reference baselineNamed: 'NeoYAML' at: 'abc'.
	self assert: (source beginsWith: 'caf').
	self assert: source size equals: 4
]

{ #category : #'tests-api' }
MPinGitHubResolverTest >> testTokenFromEnvironmentIsNotKept [
	"load saves the image with everything in it."

	| resolver |
	resolver := MPinGitHubResolver new.
	resolver token.
	self assert: (resolver instVarNamed: 'token') isNil
]

{ #category : #'tests-api' }
MPinGitHubResolverTest >> testUnexpectedPageSignalsError [

	| resolver |
	resolver := self resolverAnswering: [ :request |
		            ZnResponse ok: (ZnEntity html: '<html>Please log in</html>') ].
	self should: [ resolver tagsOf: self reference ] raise: MPinError
]

{ #category : #'tests-raw' }
MPinGitHubResolverTest >> testFetchEmptyFileAnswersEmptyString [

	| resolver |
	resolver := self resolverAnswering: [ :request | ZnResponse ok: (ZnEntity bytes: #[  ]) ].
	self assert: (resolver fetch: self reference baselineNamed: 'NeoYAML' at: 'abc') equals: ''
]
