"
I am the abstract interface for turning an `MPinReference` into a commit SHA, listing the
tags of its repository, and reading a remote baseline source (Tonel or FileTree) at a
commit. Subclasses implement `resolveSha:`, `defaultBranchOf:`, `listTags:`,
`fetch:path:at:` and `listFiles:path:at:`; I build the rest on them.

A subclass for a host also answers its `scheme`, such as `github`, on the class side, and the
project of a git remote (`projectKeyOfRemote:`). Nothing else is needed to support a host:
loading the subclass is enough.
"
Class {
	#name : #MPinResolver,
	#superclass : #Object,
	#category : #'MetacelloPin-Core-Hosts'
}

{ #category : #hosts }
MPinResolver class >> classFor: aReference [
	"Answer the resolver class for the host of aReference, or nil if it is not supported."

	aReference scheme ifNil: [ ^ nil ].
	^ self allSubclasses
		  detect: [ :each | each scheme = aReference scheme ]
		  ifNone: [ nil ]
]

{ #category : #'instance creation' }
MPinResolver class >> default [
	"Answer a resolver for references to any supported host."

	^ MPinSchemeResolver new
]

{ #category : #hosts }
MPinResolver class >> projectKeyOfRemote: aUrl [
	"Answer 'owner/project' in lowercase for the URL of a git remote on my host, or nil for
	any other remote."

	^ nil
]

{ #category : #hosts }
MPinResolver class >> repositoryKeyOfRemote: aUrl [
	"Answer the MPinReference>>repositoryKey for the URL of a git remote, or nil if its host
	is not supported."

	self allSubclasses do: [ :each |
		(each projectKeyOfRemote: aUrl) ifNotNil: [ :key |
			^ each scheme , '://' , key ] ].
	^ nil
]

{ #category : #hosts }
MPinResolver class >> scheme [
	"Answer the part before :// in the repository descriptions I resolve, or nil if I am not
	for one host."

	^ nil
]

{ #category : #resolving }
MPinResolver >> defaultBranchOf: aReference [

	self subclassResponsibility
]

{ #category : #resolving }
MPinResolver >> fetch: aReference baselineNamed: aProjectName at: aSha [
	"Answer the Tonel source of BaselineOf<aProjectName> at aSha, or nil if it cannot be
	read."

	^ self fetch: aReference path: (aReference baselineFilePathFor: aProjectName) at: aSha
]

{ #category : #resolving }
MPinResolver >> fetch: aReference path: aPath at: aSha [
	"Answer the file at aPath at aSha, or nil."

	self subclassResponsibility
]

{ #category : #resolving }
MPinResolver >> fetchFileTree: aReference baselineNamed: aProjectName at: aSha [
	"Answer the FileTree instance method files of BaselineOf<aProjectName> at aSha, or nil
	if there are none. Baselines often split their specs over several methods (baseline:
	calling baselineCommon: and so on), so read up to maxFileTreeMethods of them; if there is
	no such directory, try baseline..st alone."

	| directory names files |
	directory := (aReference fileTreeClassPathFor: aProjectName) , '/instance'.
	names := [ self listFiles: aReference path: directory at: aSha ]
		         on: MPinNotFoundError
		         do: [ #( 'baseline..st' ) ].
	names := (names select: [ :each | self class isFileTreeMethodFileName: each ]) sorted.
	names := names first: (names size min: self maxFileTreeMethods).
	files := (names collect: [ :each |
		          self fetch: aReference path: directory , '/' , each at: aSha ]) reject: [
		         :each | each isNil ].
	^ files ifEmpty: [ nil ]
]

{ #category : #testing }
MPinResolver class >> isFileTreeMethodFileName: aString [
	"These names come from the network and go into a URL. Accept ASCII letters, digits, '.'
	and '_', ending in .st; FileTree stores the selector baseline: as baseline..st."

	^ aString isString and: [
		  (aString endsWith: '.st') and: [
			  aString size <= 200 and: [
				  aString allSatisfy: [ :each |
					  (MPinReference isAsciiAlphaNumeric: each) or: [ '._' includes: each ] ] ] ] ]
]

{ #category : #resolving }
MPinResolver >> hasBranch: aReference [
	"Answer whether the ref of aReference names a branch."

	self subclassResponsibility
]

{ #category : #resolving }
MPinResolver >> listFiles: aReference path: aPath at: aSha [
	"Answer the names of the files in the directory aPath at aSha."

	self subclassResponsibility
]

{ #category : #accessing }
MPinResolver >> maxFileTreeMethods [

	^ 100
]

{ #category : #resolving }
MPinResolver >> listTags: aReference [
	"Answer the tags as associations from tag name to commit SHA."

	self subclassResponsibility
]

{ #category : #resolving }
MPinResolver >> refLabelFor: aReference [

	^ aReference hasRef
		  ifTrue: [ aReference ref ]
		  ifFalse: [ self defaultBranchOf: aReference ]
]

{ #category : #resolving }
MPinResolver >> resolve: aReference [
	"Answer the commit SHA of aReference in lowercase, or signal MPinError if the answer is
	not a 40-character SHA. It is checked because it gets written into baseline sources and
	lock scripts."

	| sha |
	sha := (self resolveSha: aReference) asString trimBoth asLowercase.
	(MPinReference isCommitSha: sha) ifFalse: [
		^ MPinError signal: 'not a commit SHA for ' , aReference url ].
	^ sha
]

{ #category : #resolving }
MPinResolver >> resolveSha: aReference [

	self subclassResponsibility
]

{ #category : #resolving }
MPinResolver >> tagsOf: aReference [
	"Answer the tags (tag name -> commit SHA). They come from the network and end up in
	baseline sources, so drop any without a safe ref name or a valid commit SHA."

	^ ((self listTags: aReference)
		   select: [ :each |
				   (each key isString and: [ MPinReference isSafeName: each key ]) and: [
					   each value isString and: [ MPinReference isCommitSha: each value ] ] ]
		   thenCollect: [ :each | each key -> each value asLowercase ]) asArray
]
