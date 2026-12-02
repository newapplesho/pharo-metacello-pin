"
I am a stub: I take the place of `MPinGitHubResolver` in tests and never use the network.
Tests fill my dictionaries with the SHAs, tags, default branch and remote baseline sources
I answer. For a ref they did not add, `resolveSha:` signals `MPinError`.
"
Class {
	#name : #MPinStubResolver,
	#superclass : #MPinResolver,
	#instVars : [
		'shas',
		'sources',
		'defaultBranch',
		'tags',
		'fileTreeSources'
	],
	#category : #'MetacelloPin-Tests'
}

{ #category : #accessing }
MPinStubResolver >> at: aKey sha: aSha [
	"aKey is 'owner/project@ref'."

	shas at: aKey put: aSha
]

{ #category : #accessing }
MPinStubResolver >> baselineNamed: aProjectName source: aString [

	sources at: aProjectName put: aString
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

{ #category : #initialization }
MPinStubResolver >> initialize [

	super initialize.
	shas := Dictionary new.
	sources := Dictionary new.
	tags := Dictionary new.
	fileTreeSources := Dictionary new.
	defaultBranch := 'main'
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

{ #category : #resolving }
MPinStubResolver >> resolveSha: aReference [

	^ shas
		  at: aReference projectKey , '@' , aReference refOrHead
		  ifAbsent: [ MPinError signal: 'unknown ref ' , aReference url ]
]
