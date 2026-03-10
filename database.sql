CREATE TABLE IF NOT EXISTS `multijobs` (
  `citizenid` VARCHAR(100) NOT NULL,
  `jobdata` TEXT DEFAULT NULL,
  CONSTRAINT `pk_multijobs` PRIMARY KEY (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `multijobs_removed` (
  `citizenid` VARCHAR(100) NOT NULL,
  `jobdata` TEXT DEFAULT NULL,
  CONSTRAINT `pk_multijobs_removed` PRIMARY KEY (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
