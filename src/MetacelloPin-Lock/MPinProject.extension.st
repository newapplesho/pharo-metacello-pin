Extension { #name : #MPinProject }

{ #category : #'*MetacelloPin-Lock' }
MPinProject >> baselinesToLock [
	"Answer an MPinBaseline for each of my baselines, or signal MPinError if one cannot be
	parsed: a lock made from half the references would lose the other half. Also signal it if
	two baselines have the same name, such as a Tonel copy and an old FileTree one: the lock
	could follow one of them while load loads the other."

	| sources |
	sources := self sources.
	(sources collect: [ :each | each name ] as: Set) do: [ :name |
		| same |
		same := sources select: [ :each | each name = name ].
		same size > 1 ifTrue: [
			MPinError signal: 'BaselineOf' , name , ' is in more than one place: '
				, (', ' join: (same collect: [ :each | each location ]))
				, '; use a folder that has only one of them' ] ].
	^ [
		  (sources sorted: [ :a :b | a name < b name ]) collect: [ :each |
			  MPinBaseline name: each name dependencies:
				  (MPinOccurrence dependenciesIn: each occurrencesRead) ] ]
		  on: MPinUnparsableMethod
		  do: [ :signal | MPinError signal: signal messageText ]
]

{ #category : #'*MetacelloPin-Lock' }
MPinProject >> lock [
	"Answer the lockfile of my dependency tree. It prints as the lock script."

	^ self lockWith: self resolver
]

{ #category : #'*MetacelloPin-Lock' }
MPinProject >> lockWith: aResolver [

	^ (MPinLocker resolver: aResolver) lockBaselines: self baselinesToLock
]
