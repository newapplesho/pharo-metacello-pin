"
I resolve references through the GitHub REST API and read baseline sources from
raw.githubusercontent.com. A token in the `GITHUB_TOKEN` environment variable raises the
API rate limit. `cache` keeps the API answers for this run.
"
Class {
	#name : #MPinGitHubResolver,
	#superclass : #MPinResolver,
	#instVars : [
		'token',
		'cache',
		'apiUrl',
		'rawUrl'
	],
	#category : #'MetacelloPin-GitHub'
}

{ #category : #private }
MPinGitHubResolver >> apiGet: aPath accept: aMimeTypeString [
	"Answer GitHub's response to aPath, or signal MPinError if it is not a success. When a
	repository was renamed, GitHub redirects requests for its old name."

	^ self apiGet: aPath accept: aMimeTypeString redirects: 3
]

{ #category : #private }
MPinGitHubResolver >> apiGet: aPath accept: aMimeTypeString redirects: anInteger [
	"Zinc does not follow redirects here, because it would resend the Authorization header
	even to another host. I follow them myself, but only within the API."

	| client |
	client := ZnClient new
		          url: apiUrl , aPath;
		          followRedirects: false;
		          headerAt: 'Accept' put: aMimeTypeString;
		          yourself.
	self token ifNotEmpty: [ :value |
		client headerAt: 'Authorization' put: 'Bearer ' , value ].
	^ self request: [
			  client get.
			  (anInteger > 0 and: [ self isRedirectWithinApi: client response ])
				  ifTrue: [
						  self
							  apiGet: (client response location asString allButFirst: apiUrl size)
							  accept: aMimeTypeString
							  redirects: anInteger - 1 ]
				  ifFalse: [
						  self checkStatusOf: client for: aPath.
						  client contents ifNil: [ '' ] ] ]
		  with: client
]

{ #category : #private }
MPinGitHubResolver >> checkStatusOf: aClient for: aPath [

	aClient isSuccess ifFalse: [
			(self errorClassFor: aClient response code) signal:
				'GitHub ' , aPath , ' answered ' , aClient response code printString ]
]

{ #category : #private }
MPinGitHubResolver >> decoded: aByteArray [
	"Some old sources have accented letters that are not UTF-8. Read those as Latin-1: the
	repository descriptions are ASCII in either encoding."

	^ [ aByteArray utf8Decoded ]
		  on: ZnCharacterEncodingError
		  do: [ aByteArray decodeWith: #latin1 ]
]

{ #category : #private }
MPinGitHubResolver >> errorClassFor: aStatusCode [
	"404 is a missing repository, file or ref, or a private one; 409 an empty repository; 422 a
	ref that names no commit; 451 a repository blocked for legal reasons. A redirect
	that gets here leads out of the API. None of these get better by trying again later."

	^ (#( 301 302 307 308 404 409 422 451 ) includes: aStatusCode)
		  ifTrue: [ MPinNotFoundError ]
		  ifFalse: [ MPinError ]
]

{ #category : #resolving }
MPinGitHubResolver >> defaultBranchOf: aReference [

	^ cache
		  at: aReference projectKey , '/default_branch'
		  ifAbsentPut: [ self readDefaultBranchOf: aReference ]
]

{ #category : #resolving }
MPinGitHubResolver >> listFiles: aReference path: aPath at: aSha [

	| listing |
	listing := self parseJson: (self
			            apiGet:
			            '/repos/' , aReference projectKey , '/contents/' , aPath , '?ref=' , aSha
			            accept: 'application/vnd.github+json').
	listing isArray ifFalse: [
		^ MPinNotFoundError signal: 'not a directory: ' , aPath , ' in ' , aReference projectKey ].
	^ (listing
		   select: [ :each |
		   each isDictionary and: [ (each at: 'type' ifAbsent: [ nil ]) = 'file' ] ]
		   thenCollect: [ :each | each at: 'name' ifAbsent: [ nil ] ]) asArray
]

{ #category : #resolving }
MPinGitHubResolver >> fetch: aReference path: aPath at: aSha [
	"Answer the file, or nil if it does not exist. Zinc answers nil for an empty file.
	Requests to raw.githubusercontent.com go out without the token."

	| client |
	client := ZnClient new
		          url: rawUrl , '/' , aReference projectKey , '/' , aSha , '/' , aPath;
		          beBinary;
		          yourself.
	^ [
		  self request: [
				  client get.
				  self checkStatusOf: client for: aPath.
				  self decoded: (client contents ifNil: [ #[  ] ]) asByteArray ]
			  with: client ]
		  on: MPinNotFoundError
		  do: [ nil ]
]

{ #category : #resolving }
MPinGitHubResolver >> hasBranch: aReference [

	| key |
	key := aReference projectKey , '/branches/' , aReference ref.
	^ cache at: key ifAbsentPut: [
		  [
		  self apiGet: '/repos/' , key accept: 'application/vnd.github+json'.
		  true ]
			  on: MPinNotFoundError
			  do: [ false ] ]
]

{ #category : #private }
MPinGitHubResolver >> isRedirectWithinApi: aResponse [

	^ aResponse isRedirect and: [
		  aResponse location asString beginsWith: apiUrl , '/' ]
]

{ #category : #resolving }
MPinGitHubResolver >> listTags: aReference [
	"Answer the tags, cached per repository. The API answers up to 100 tags per page, not in
	version order, so read pages until one has fewer than 100, at most maxTagPages; tags
	after that are ignored."

	^ cache
		  at: aReference projectKey , '/tags'
		  ifAbsentPut: [ self readTagPagesOf: aReference ]
]

{ #category : #private }
MPinGitHubResolver >> readDefaultBranchOf: aReference [

	| repository |
	repository := self parseJson: (self
			               apiGet: '/repos/' , aReference projectKey
			               accept: 'application/vnd.github+json').
	(repository isDictionary and: [ (repository at: 'default_branch' ifAbsent: [ nil ]) isString ])
		ifFalse: [
			^ MPinError signal: 'no default branch in the answer for ' , aReference projectKey ].
	^ repository at: 'default_branch'
]

{ #category : #private }
MPinGitHubResolver >> readTagPagesOf: aReference [

	| tags page |
	tags := OrderedCollection new.
	1 to: self maxTagPages do: [ :index |
			page := self parseJson: (self
					          apiGet: '/repos/' , aReference projectKey , '/tags?per_page=100&page='
						          , index printString
					          accept: 'application/vnd.github+json').
			page isArray ifFalse: [
				^ MPinError signal: 'unexpected tag list for ' , aReference projectKey ].
			page do: [ :each | tags add: (self tagFrom: each) ].
			page size < 100 ifTrue: [ ^ tags asArray ] ].
	^ tags asArray
]

{ #category : #accessing }
MPinGitHubResolver >> maxTagPages [

	^ 10
]

{ #category : #private }
MPinGitHubResolver >> parseJson: aString [
	"API answers are untrusted, and STONJSON fromString: would instantiate any class they
	name (Point[1,2]). MPinSafeSTONReader signals MPinError on a class reference instead."

	^ [ MPinSafeSTONReader read: aString ]
		  on: MPinError
		  do: [ :error | MPinError signal: 'GitHub did not answer JSON: ' , error messageText ]
]

{ #category : #private }
MPinGitHubResolver >> tagFrom: aDictionary [

	| commit |
	aDictionary isDictionary ifFalse: [ ^ nil -> nil ].
	commit := aDictionary at: 'commit' ifAbsent: [ nil ].
	^ (aDictionary at: 'name' ifAbsent: [ nil ])
	  -> (commit isDictionary ifTrue: [ commit at: 'sha' ifAbsent: [ nil ] ])
]

{ #category : #initialization }
MPinGitHubResolver >> initialize [

	super initialize.
	cache := Dictionary new.
	apiUrl := 'https://api.github.com'.
	rawUrl := 'https://raw.githubusercontent.com'
]

{ #category : #accessing }
MPinGitHubResolver >> apiUrl: aString rawUrl: anotherString [
	"Point me at other hosts; the tests use a local server."

	apiUrl := aString.
	rawUrl := anotherString
]

{ #category : #private }
MPinGitHubResolver >> request: aBlock with: aClient [
	"Answer the value of aBlock. Turn connection errors, which come from Zinc and the socket
	classes, into MPinError."

	^ [
		  aBlock
			  on: Error - MPinError
			  do: [ :error |
					  MPinError signal: 'cannot read ' , aClient request url printString , ': '
						  , error class name , ' ' , (error messageText ifNil: [ '' ]) ] ] ensure: [
		  aClient close ]
]

{ #category : #resolving }
MPinGitHubResolver >> resolveSha: aReference [

	| key |
	key := aReference projectKey , '/commits/' , aReference refOrHead.
	^ cache
		  at: key
		  ifAbsentPut: [ self apiGet: '/repos/' , key accept: 'application/vnd.github.sha' ]
]

{ #category : #accessing }
MPinGitHubResolver >> token [
	"Read the environment each time and do not keep the answer: load saves the image."

	^ token ifNil: [ OSEnvironment current at: 'GITHUB_TOKEN' ifAbsent: [ '' ] ]
]

{ #category : #accessing }
MPinGitHubResolver >> token: aString [

	token := aString
]

{ #category : #hosts }
MPinGitHubResolver class >> projectKeyOfRemote: aUrl [
	"Answer 'owner/project' in lowercase for the URL of a git remote on GitHub, such as
	https://github.com/svenvc/NeoJSON.git or git@github.com:svenvc/NeoJSON.git, or nil for
	any other remote."

	| host key |
	host := #( '://github.com/' '@github.com/' '@github.com:' )
		        detect: [ :each | aUrl includesSubstring: each ]
		        ifNone: [ ^ nil ].
	key := aUrl allButFirst: (aUrl findString: host) + host size - 1.
	^ ((key withoutSuffix: '/') withoutSuffix: '.git') asLowercase
]

{ #category : #hosts }
MPinGitHubResolver class >> scheme [

	^ 'github'
]
