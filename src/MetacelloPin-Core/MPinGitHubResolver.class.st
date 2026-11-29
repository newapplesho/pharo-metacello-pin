"
I resolve references through the GitHub REST API and read baseline sources from
raw.githubusercontent.com. A token in the `GITHUB_TOKEN` environment variable raises the
API rate limit.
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
	#category : #'MetacelloPin-Core'
}

{ #category : #private }
MPinGitHubResolver >> apiGet: aPath accept: aMimeTypeString [
	"Answer the body of the API answer for aPath, or signal MPinError if the status is not a
	success. Redirects are not followed, so they fail too: Zinc would resend the
	Authorization header to the redirect target, even on another host."

	| client |
	client := ZnClient new
		          url: apiUrl , aPath;
		          followRedirects: false;
		          headerAt: 'Accept' put: aMimeTypeString;
		          yourself.
	self token ifNotEmpty: [ :value |
		client headerAt: 'Authorization' put: 'Bearer ' , value ].
	^ [ self contentsOf: client for: aPath ] ensure: [ client close ]
]

{ #category : #private }
MPinGitHubResolver >> contentsOf: aClient for: aPath [

	aClient get.
	aClient isSuccess ifFalse: [
			^ MPinError signal:
				  'GitHub API ' , aPath , ' answered ' , aClient response code printString ].
	^ aClient contents
]

{ #category : #resolving }
MPinGitHubResolver >> defaultBranchOf: aReference [

	| json |
	json := self
		        apiGet: '/repos/' , aReference projectKey
		        accept: 'application/vnd.github+json'.
	^ (self parseJson: json) at: 'default_branch'
]

{ #category : #resolving }
MPinGitHubResolver >> listFiles: aReference path: aPath at: aSha [

	| listing |
	listing := self parseJson: (self
			            apiGet:
			            '/repos/' , aReference projectKey , '/contents/' , aPath , '?ref=' , aSha
			            accept: 'application/vnd.github+json').
	listing isArray ifFalse: [
		^ MPinError signal: 'not a directory: ' , aPath , ' in ' , aReference projectKey ].
	^ (listing
		   select: [ :each |
		   each isDictionary and: [ (each at: 'type' ifAbsent: [ nil ]) = 'file' ] ]
		   thenCollect: [ :each | each at: 'name' ifAbsent: [ nil ] ]) asArray
]

{ #category : #resolving }
MPinGitHubResolver >> fetch: aReference path: aPath at: aSha [
	"Answer the file, or nil if the server answers an error status. Requests to
	raw.githubusercontent.com go out without the token."

	| client |
	client := ZnClient new url:
		          rawUrl , '/' , aReference projectKey , '/' , aSha , '/' , aPath.
	^ [
		  client get.
		  client isSuccess
			  ifTrue: [ client contents ]
			  ifFalse: [ nil ] ] ensure: [ client close ]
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

	^ (MPinSafeSTONReader on: aString readStream) next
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

	^ token ifNil: [
		  token := OSEnvironment current at: 'GITHUB_TOKEN' ifAbsent: [ '' ] ]
]

{ #category : #accessing }
MPinGitHubResolver >> token: aString [

	token := aString
]
