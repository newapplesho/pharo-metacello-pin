"
I read the text of a `metacello.lock` file back into an `MPinLockfile`.

I only accept literals, lists and maps (`MPinSafeSTONReader`), check every name, URL and
SHA, and signal `MPinError` for anything unexpected, such as a merge conflict git left in
the file, instead of guessing.
"
Class {
	#name : #MPinLockfileReader,
	#superclass : #Object,
	#category : #'MetacelloPin-Lock'
}

{ #category : #private }
MPinLockfileReader >> baselineFrom: aMap [

	| name |
	self check: aMap isDictionary description: 'a baseline is not a map'.
	name := self stringAt: #name in: aMap.
	self check: (self isClassName: name) description: 'not a valid #name: ' , name.
	^ MPinBaseline name: name dependencies: (self dependenciesIn: aMap)
]

{ #category : #private }
MPinLockfileReader >> check: aBoolean description: aString [

	aBoolean ifFalse: [ MPinError signal: aString ]
]

{ #category : #private }
MPinLockfileReader >> checkUnique: aCollectionOfEntries [

	self
		check: (aCollectionOfEntries collect: [ :each | each name -> each reference url ] as: Set)
				size = aCollectionOfEntries size
		description: 'a project is listed twice'
]

{ #category : #private }
MPinLockfileReader >> dependenciesIn: aMap [

	^ (self listAt: #dependencies in: aMap) collect: [ :each | self dependencyFrom: each ]
]

{ #category : #private }
MPinLockfileReader >> dependencyFrom: aMap [

	| dependency |
	self check: aMap isDictionary description: 'a dependency is not a map'.
	dependency := MPinDependency
		              name: (self stringAt: #name in: aMap)
		              repository: (self stringAt: #repository in: aMap).
	(aMap includesKey: #for) ifTrue: [
		dependency platforms: (MPinPlatforms blocks: ((self listAt: #for in: aMap) collect: [ :each |
				 self check: each isString description: '#for is not a list of strings'.
				 (each substrings: ' ') collect: [ :attribute | attribute asSymbol ] ])) ].
	dependency isPackage: (self isPackage: aMap).
	(aMap includesKey: #notLocked) ifTrue: [
		^ dependency notLocked: (self stringAt: #notLocked in: aMap) ].
	self checkRequest: dependency.
	^ dependency
]

{ #category : #private }
MPinLockfileReader >> checkRequest: aDependency [

	| reference |
	self
		check: (aDependency isPackage
				 ifTrue: [ MPinReference isSafeName: aDependency name ]
				 ifFalse: [ self isBaselineName: aDependency name ])
		description: 'not a valid #name: ' , aDependency name.
	reference := aDependency reference.
	self
		check: (reference isSupported and: [ reference isWellFormed ])
		description: aDependency name , ' has no valid #repository'.
	self
		check: (aDependency isPackage not or: [ reference isPinned ])
		description: 'the package ' , aDependency name , ' has neither a SHA nor #notLocked'
]

{ #category : #private }
MPinLockfileReader >> entryFrom: aMap [

	| request entry |
	self check: aMap isDictionary description: 'a project is not a map'.
	request := MPinDependency
		           name: (self stringAt: #name in: aMap)
		           repository: (self stringAt: #repository in: aMap).
	self checkRequest: request.
	entry := MPinLockEntry for: request sha: (self stringAt: #commit in: aMap).
	self checkCommitOf: entry.
	entry dependencies: (self dependenciesIn: aMap).
	(aMap includesKey: #warning) ifTrue: [
		entry warning: (self stringAt: #warning in: aMap) ].
	(aMap includesKey: #overriddenBy) ifTrue: [
			entry overrideRef: (self stringAt: #overriddenBy in: aMap).
			self
				check: (entry reference isPinned not and: [
						 MPinReference isSafeName: entry overrideRef ])
				description: entry name , ' has no valid #overriddenBy' ].
	^ entry
]

{ #category : #private }
MPinLockfileReader >> checkCommitOf: anEntry [

	self
		check: (MPinReference isCommitSha: anEntry sha)
		description: anEntry name , ' has no #commit with a full SHA'.
	anEntry reference isPinned ifTrue: [
		self
			check: anEntry reference ref = anEntry sha
			description: anEntry name , ' has another #commit than its #repository' ]
]

{ #category : #testing }
MPinLockfileReader >> isBaselineName: aString [

	^ aString notEmpty and: [
		  aString allSatisfy: [ :each | MPinReference isAsciiAlphaNumeric: each ] ]
]

{ #category : #testing }
MPinLockfileReader >> isClassName: aString [
	"The baselines of the project itself can have any name a class can have. Nothing is
	downloaded by that name."

	^ aString notEmpty and: [
		  aString allSatisfy: [ :each | each isAlphaNumeric or: [ each = $_ ] ] ]
]

{ #category : #private }
MPinLockfileReader >> isPackage: aMap [

	| value |
	value := aMap at: #package ifAbsent: [ ^ false ].
	self check: (#( true false ) includes: value) description: '#package is not a boolean'.
	^ value
]

{ #category : #private }
MPinLockfileReader >> listAt: aKey in: aMap [

	| list |
	list := aMap at: aKey ifAbsent: [ nil ].
	self check: list isArray description: aKey printString , ' is not a list'.
	^ list
]

{ #category : #private }
MPinLockfileReader >> lockfileFrom: aMap [

	| projects baselines |
	self check: aMap isDictionary description: 'not a map'.
	self
		check: (aMap at: #version ifAbsent: [ nil ]) = MPinLockfile formatVersion
		description: 'this metacello-pin reads #version ' , MPinLockfile formatVersion printString
			, ' only'.
	baselines := (self listAt: #baselines in: aMap) collect: [ :each | self baselineFrom: each ].
	projects := (self listAt: #projects in: aMap) collect: [ :each | self entryFrom: each ].
	self checkUnique: projects.
	^ (MPinLockfile baselines: baselines projects: projects)
		  directory: (self stringAt: #directory in: aMap);
		  yourself
]

{ #category : #reading }
MPinLockfileReader >> read: aString [
	"Answer the MPinLockfile that aString describes, or signal MPinError."

	^ [ self lockfileFrom: (MPinSafeSTONReader read: aString) ]
		  on: MPinError
		  do: [ :error |
				  MPinError signal: 'cannot read ' , MPinLockfile fileName , ': '
					  , error messageText
					  , '. Restore it from git, or delete it and run lock again' ]
]

{ #category : #private }
MPinLockfileReader >> stringAt: aKey in: aMap [

	| value |
	value := aMap at: aKey ifAbsent: [ nil ].
	self check: value isString description: aKey printString , ' is not a string'.
	^ value
]
