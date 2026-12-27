"
I am a stub: I take the place of `MPinGitHubResolver` in tests and never use the network.
Tests fill my dictionaries with the SHAs, tags, default branch and remote baseline sources
I answer. For a ref they did not add, `resolveSha:` signals `MPinNotFoundError`, and after
`disconnect` everything signals `MPinError`, like GitHub without a connection.
"
Class {
	#name : #MPinStubResolver,
	#superclass : #MPinResolver,
	#instVars : [
		'shas',
		'sources',
		'defaultBranch',
		'tags',
		'fileTreeSources',
		'branches',
		'isDisconnected',
		'resolved'
	],
	#category : #'MetacelloPin-Tests'
}

{ #category : #accessing }
MPinStubResolver >> at: aKey sha: aSha [
	"aKey is 'owner/project@ref'."

	shas at: aKey put: aSha
]

{ #category : #accessing }
MPinStubResolver >> branch: aKey [
	"aKey is 'owner/project@branch'. Other refs are not branches."

	branches add: aKey
]

{ #category : #accessing }
MPinStubResolver >> baselineNamed: aProjectName source: aString [

	sources at: aProjectName put: aString
]

{ #category : #private }
MPinStubResolver >> checkConnection [

	isDisconnected ifTrue: [ MPinError signal: 'no connection' ]
]

{ #category : #simulating }
MPinStubResolver >> disconnect [

	isDisconnected := true
]

{ #category : #accessing }
MPinStubResolver >> removeBaselineNamed: aProjectName [

	sources removeKey: aProjectName
]

{ #category : #resolving }
MPinStubResolver >> defaultBranch: aString [

	defaultBranch := aString
]

{ #category : #resolving }
MPinStubResolver >> defaultBranchOf: aReference [

	^ defaultBranch
]

{ #category : #resolving }
MPinStubResolver >> fetch: aReference baselineNamed: aProjectName at: aSha [

	self checkConnection.
	^ sources at: aProjectName ifAbsent: [ nil ]
]

{ #category : #accessing }
MPinStubResolver >> fileTreeBaselineNamed: aProjectName source: aString [
	"Make aString the only FileTree method file of BaselineOf<aProjectName>, with no Tonel
	source."

	fileTreeSources at: aProjectName put: aString
]

{ #category : #resolving }
MPinStubResolver >> fetchFileTree: aReference baselineNamed: aProjectName at: aSha [

	^ (fileTreeSources at: aProjectName ifAbsent: [ ^ nil ]) in: [ :source | { source } ]
]

{ #category : #resolving }
MPinStubResolver >> fetch: aReference path: aPath at: aSha [
	"Sources are looked up by baseline name instead (fetch:baselineNamed:at:)."

	^ nil
]

{ #category : #resolving }
MPinStubResolver >> listFiles: aReference path: aPath at: aSha [

	^ #(  )
]

{ #category : #resolving }
MPinStubResolver >> hasBranch: aReference [

	self checkConnection.
	^ branches includes: aReference projectKey , '@' , aReference ref
]

{ #category : #initialization }
MPinStubResolver >> initialize [

	super initialize.
	shas := Dictionary new.
	sources := Dictionary new.
	tags := Dictionary new.
	fileTreeSources := Dictionary new.
	branches := Set new.
	resolved := Bag new.
	defaultBranch := 'main'.
	isDisconnected := false
]

{ #category : #resolving }
MPinStubResolver >> listTags: aReference [

	^ tags at: aReference projectKey ifAbsent: [ #(  ) ]
]

{ #category : #accessing }
MPinStubResolver >> project: aProjectKey tags: aCollectionOfAssociations [
	"aProjectKey is 'owner/project'; the tags are name -> SHA associations."

	tags at: aProjectKey put: aCollectionOfAssociations
]

{ #category : #accessing }
MPinStubResolver >> resolved [
	"Answer the project keys that resolveSha: was asked for, once for each time."

	^ resolved
]

{ #category : #resolving }
MPinStubResolver >> resolveSha: aReference [

	self checkConnection.
	resolved add: aReference projectKey.
	^ shas
		  at: aReference projectKey , '@' , aReference refOrHead
		  ifAbsent: [ MPinNotFoundError signal: 'unknown ref ' , aReference url ]
]
